#!/usr/bin/env python3
"""Manage a per-theme wallpaper and a single swaybg instance for Niri."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import random
import subprocess as sp
import tempfile
import time

root = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
folder = Path.home() / "Pictures/Wallpapers"
themes = ("mirage", "dark", "light")
defaults = {key: root / f"wallpapers/{key}.png" for key in themes}
settings = root / "ayu/wallpapers.json"


def load(path):
    return json.loads(path.read_text()) if path.exists() else {}


def save(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", delete=False) as tmp:
        json.dump(data, tmp, ensure_ascii=False, indent=2)
    os.replace(tmp.name, path)


def images():
    yield from defaults.values()
    if folder.is_dir():
        yield from sorted((p for p in folder.iterdir() if p.is_file() and
                           p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}),
                          key=lambda p: p.name.casefold())


def prepare(path):
    if path.suffix.lower() != ".webp":
        return path
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "ayu/webp"
    cache.mkdir(parents=True, exist_ok=True, mode=0o700)
    key = hashlib.sha256(os.fsencode(path) + str(path.stat().st_mtime_ns).encode()).hexdigest()
    dest = cache / (key + ".png")
    if not dest.exists():
        with tempfile.TemporaryDirectory(dir=cache) as tmp:
            out = Path(tmp) / "image.png"
            sp.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-i", str(path),
                    "-frames:v", "1", "-threads", "1", str(out)], check=True, timeout=20)
            out.replace(dest)
    return dest


def show(path, color, runtime):
    previous = []
    pidfile = runtime / "ayu-swaybg.json"
    old = load(pidfile)
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid() or (proc / "comm").read_text().strip() != "swaybg":
                continue
            args = (proc / "cmdline").read_bytes().split(b"\0")
            # Adopt the stock Niri wallpaper on the first run only.
            managed = old.get("pid") == int(proc.name) and os.fsencode(old["image"]) in args
            if managed or (not old and any(bytes(p) in args for p in defaults.values())):
                previous.append(int(proc.name))
        except (OSError, ValueError):
            continue
    image = prepare(path)
    child = sp.Popen(["swaybg", "-c", "#" + color, "-i", str(image), "-m", "fill"],
                     stdin=sp.DEVNULL, stdout=sp.DEVNULL, stderr=sp.DEVNULL, start_new_session=True)
    time.sleep(.35)
    if child.poll() is not None:
        raise RuntimeError("swaybg не смог открыть изображение")
    save(pidfile, {"pid": child.pid, "image": str(image)})
    for pid in previous:
        try:
            os.kill(pid, 15)
        except ProcessLookupError:
            pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("list", "set", "random", "reset", "restore"))
    parser.add_argument("image", nargs="?")
    args = parser.parse_args()
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    lock = (runtime / "ayu-wallpaper.lock").open("a")
    fcntl.flock(lock, fcntl.LOCK_EX)
    state = load(root / "ayu/current.json")
    theme = state.get("theme", "mirage")
    color = state.get("colors", {}).get("base", "191e2a")
    choices = load(settings)
    default = defaults[theme]
    selected = Path(choices.get(theme, default))
    if not selected.is_file():
        selected = default
    if args.action == "list":
        folder.mkdir(parents=True, exist_ok=True)
        items = []
        for p in images():
            try:
                url = prepare(p).as_uri()
            except (OSError, sp.SubprocessError):
                continue
            name = "Ayu " + p.stem.title() if p in defaults.values() else p.stem
            items.append(dict(name=name, path=str(p), url=url, active=p == selected))
        print(json.dumps(dict(items=items, theme="Ayu " + theme.title(), folder=str(folder))))
        return
    if args.action == "set":
        selected = Path(args.image)
        if selected not in images():
            raise ValueError("Файл отсутствует в галерее")
    elif args.action == "random":
        selected = random.choice([p for p in images() if p != selected and p.is_file()])
    elif args.action == "reset":
        selected = default
    try:
        show(selected, color, runtime)
    except (OSError, RuntimeError, sp.SubprocessError):
        if args.action != "restore" or selected == default:
            raise
        show(default, color, runtime)
    if args.action != "restore":
        if selected == default:
            choices.pop(theme, None)
        else:
            choices[theme] = str(selected)
        save(settings, choices)


if __name__ == "__main__":
    main()
