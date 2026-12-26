#!/usr/bin/env python3
"""Switch Ayu colors in installed dotfiles, keeping unrelated local edits."""
import argparse
import configparser
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import tempfile
from io import StringIO

root = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
home = root / "ayu"
themes = ("mirage", "dark", "light")
files = (
    "niri/config.kdl", "waybar/style.css", "mako/config", "fuzzel/fuzzel.ini",
    "swaylock/config", "swayosd/style.css", "quickshell/mirage/shell.qml",
    "alacritty/alacritty.toml", "starship.toml", "btop/themes/ayu-mirage.theme",
)
schema = "org.gnome.desktop.interface"
qt_file = "qt6ct/qt6ct.conf"
state_file = "ayu/current.json"


def choose(current):
    labels = [("•  " if key == current else "    ") + "Ayu " + key.title() for key in themes]
    pick = sp.run(["fuzzel", "--dmenu", "--only-match", "--index", "--lines", "3",
                   "--prompt", "Тема › "], input="\n".join(labels) + "\n",
                  text=True, capture_output=True)
    if pick.returncode:
        raise SystemExit(0)
    return themes[int(pick.stdout)]


def qt_colors(colors):
    roles = ("text panel border hover base track text title text background panel shadow "
             "accent base blue purple tile title panel text muted accent").split()
    lines = ["[ColorScheme]"]
    for group in ("active", "inactive", "disabled"):
        values = [colors["muted" if group == "disabled" and k == "text" else k] for k in roles]
        lines.append(group + "_colors=" + ", ".join("#ff" + v for v in values))
    return "\n".join(lines) + "\n"


def configure_qt(changes, state, target, colors):
    path = root / qt_file
    if not path.exists():
        return
    config = configparser.ConfigParser(interpolation=None, delimiters=("=",))
    config.optionxform = str
    config.read(path)
    if "Appearance" not in config:
        return
    section = config["Appearance"]
    keys = ("style", "icon_theme", "custom_palette", "color_scheme_path")
    original = state.setdefault("qt", {k: section.get(k) for k in keys})
    if target == "mirage":
        for key, value in original.items():
            if value is None:
                section.pop(key, None)
            else:
                section[key] = value
        state.pop("qt")
    else:
        name = f"qt6ct/colors/ayu-{target}.conf"
        changes[name] = qt_colors(colors)
        section.update(style="Fusion", icon_theme="Papirus-Light" if target == "light" else "Papirus-Dark",
                       custom_palette="true", color_scheme_path=str(root / name))
    out = StringIO()
    config.write(out, space_around_delimiters=False)
    changes[qt_file] = out.getvalue()


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(data.encode())
    if path.exists():
        shutil.copymode(path, tmp.name)
    os.replace(tmp.name, path)


def reload_desktop(target, colors):
    sp.run(["niri", "msg", "action", "load-config-file"], check=True)
    sp.run(["makoctl", "reload"], check=True)
    sp.run(["pkill", "-USR2", "-u", str(os.getuid()), "-x", "waybar"])
    # Only replace the wallpaper process started by this Niri configuration.
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid() or (proc / "comm").read_text().strip() != "swaybg":
                continue
            args = (proc / "cmdline").read_bytes().split(b"\0")
            if any(bytes(root / f"wallpapers/{t}.png") in args for t in themes):
                os.kill(int(proc.name), 15)
        except (OSError, ValueError):
            continue
    sp.run(["niri", "msg", "action", "spawn", "--", "swaybg", "-c", "#" + colors["base"],
            "-i", str(root / f"wallpapers/{target}.png"), "-m", "fill"], check=True)
    if sp.run(["pkill", "-u", str(os.getuid()), "-x", "swayosd-server"]).returncode == 0:
        sp.run(["niri", "msg", "action", "spawn", "--", "swayosd-server"], check=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("theme", nargs="?", choices=themes)
    parser.add_argument("--offline", action="store_true", help="Only update files")
    args = parser.parse_args()
    lock = (home / ".lock").open("a")
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    state = json.loads((root / state_file).read_text()) if (root / state_file).exists() else {}
    current = state.get("theme", "mirage")
    target = args.theme or choose(current)
    if not (root / f"wallpapers/{target}.png").is_file():
        raise ValueError(f"Нет обоев для {target}")
    palette = json.loads((home / "palette.json").read_text())
    colors = {role: row[themes.index(target)] for role, row in palette.items()}
    if len(set(colors.values())) != len(colors) or not all(re.fullmatch("[0-9a-f]{6}", c) for c in colors.values()):
        raise ValueError("Цвета палитры должны быть уникальными шестизначными HEX")
    old = state.get("colors", {k: row[0] for k, row in palette.items()})
    mapping = {row[0]: colors[k] for k, row in palette.items()}
    mapping.update({v: colors[k] for k, v in old.items() if k in colors})
    changes = {}
    for name in files:
        path = root / name
        if not path.exists():
            continue
        data = path.read_text()
        # Keep alpha and avoid changing non-color identifiers.
        pattern = r"(?<==)" if name in ("swaylock/config", "fuzzel/fuzzel.ini") else r"(?<=#)"
        data = re.sub(pattern + r"([a-fA-F0-9]{6})(?=(?:[a-fA-F0-9]{2})?\b)",
                      lambda m: mapping.get(m[1].lower(), m[1]), data)
        if name == "niri/config.kdl":
            data = re.sub(r"/wallpapers/(mirage|dark|light)\.png", f"/wallpapers/{target}.png", data)
        if data != path.read_text():
            changes[name] = data
    configure_qt(changes, state, target, colors)
    settings = {}
    previous = {}
    if not args.offline:
        light = target == "light"
        settings = {"gtk-theme": "adw-gtk3" if light else "adw-gtk3-dark",
                    "icon-theme": "Papirus-Light" if light else "Papirus-Dark",
                    "color-scheme": "prefer-light" if light else "prefer-dark"}
        previous = {k: sp.check_output(["gsettings", "get", schema, k], text=True).strip() for k in settings}
        state.setdefault("gtk", previous)
        if target == "mirage":
            settings = state.pop("gtk")
    state.update(theme=target, colors=colors)
    changes[state_file] = json.dumps(state, indent=2) + "\n"
    with tempfile.TemporaryDirectory() as test:
        candidate = Path(test) / "config.kdl"
        candidate.write_text(changes.get("niri/config.kdl") or (root / "niri/config.kdl").read_text())
        if (root / "niri/qt.kdl").exists():
            shutil.copy(root / "niri/qt.kdl", candidate.parent)
        sp.run(["niri", "validate", "-c", candidate], check=True)
    backup = Path(tempfile.mkdtemp(prefix="arch-ayu-backup.", dir=root))
    print("Резервная копия:", backup)
    for name in changes:
        path = root / name
        if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
            raise ValueError(f"Проверь ссылку {path}")
        if path.exists():
            (backup / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, backup / name)
    (backup / "gtk.json").write_text(json.dumps(previous))
    try:
        for name, data in changes.items():
            write(root / name, data)
        for k, v in settings.items():
            sp.run(["gsettings", "set", schema, k, v], check=True)
        if not args.offline:
            reload_desktop(target, colors)
    except Exception:
        for name in changes:
            if (backup / name).exists():
                write(root / name, (backup / name).read_text())
            else:
                (root / name).unlink(missing_ok=True)
        for k, v in previous.items():
            sp.run(["gsettings", "set", schema, k, v])
        raise
    print("Ayu", target.title())


if __name__ == "__main__":
    main()
