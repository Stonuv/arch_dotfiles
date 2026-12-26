#!/usr/bin/env python3
"""Build a local Ayu Mirage variant from the installed KvArcDark theme."""
import configparser
from io import StringIO
import os
from pathlib import Path
import re
import shutil
import tempfile

root = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
source = Path("/usr/share/Kvantum/KvArcDark")
if os.geteuid() == 0:
    raise SystemExit("Запусти от обычного пользователя без sudo.")
if not source.is_dir() or not shutil.which("qt6ct"):
    raise SystemExit("Установи пакеты kvantum и qt6ct.")

colors = {
    "383c4a": "1f2430", "404552": "191e2a", "3c434f": "242936",
    "414654": "343c4d", "22252e": "151a24", "343844": "1f2430",
    "3c404e": "242936", "474d5d": "343c4d", "505666": "454e60",
    "4d5367": "454e60", "444a58": "343c4d", "2d303b": "191e2a",
    "5294e2": "ffcc66", "4693e6": "eba54d", "58acff": "ffdb94",
    "5796e8": "ffcc66", "ffffffc8": "d9d7ce", "ffffff73": "8895ac",
    "009dff": "73d0ff", "9e4fff": "d4bfff", "eefcff": "d9d7ce",
}
files = {"niri/qt.kdl": 'environment {\n    QT_QPA_PLATFORMTHEME "qt6ct"\n}\n'}
for ext in ("svg", "kvconfig"):
    data = (source / f"KvArcDark.{ext}").read_text()
    data = re.sub(r"#([0-9a-fA-F]{6,8})\b",
                  lambda m: "#" + colors.get(m[1].lower(), m[1]), data)
    if ext == "kvconfig":
        data = data.replace("highlight.text.color=white", "highlight.text.color=#191e2a")
        data = data.replace("progress.indicator.text.color=white", "progress.indicator.text.color=#191e2a")
        data = data.replace("text.toggle.color=white", "text.toggle.color=#191e2a")
        data = data.replace("text.press.color=white", "text.press.color=#191e2a")
        for section in ("ItemView", "MenuItem", "MenuBarItem"):
            start = data.index(f"[{section}]")
            end = data.index("\n[", start)
            block = data[start:end].replace(".color=white", ".color=#191e2a")
            data = data[:start] + block + data[end:]
    files[f"Kvantum/AyuMirage/AyuMirage.{ext}"] = data

for name, section, settings in [
    ("Kvantum/kvantum.kvconfig", "General", {"theme": "AyuMirage"}),
    ("qt6ct/qt6ct.conf", "Appearance", {
        "style": "kvantum", "icon_theme": "Papirus-Dark", "custom_palette": "false",
    }),
]:
    config = configparser.ConfigParser(interpolation=None, delimiters=("=",))
    config.optionxform = str
    config.read(root / name)
    if section not in config:
        config.add_section(section)
    config[section].update(settings)
    out = StringIO()
    config.write(out, space_around_delimiters=False)
    files[name] = out.getvalue()

root.mkdir(parents=True, exist_ok=True)
backup = Path(tempfile.mkdtemp(prefix="arch-qt-backup.", dir=root))
print("Резервная копия:", backup)
for name in files:
    path = root / name
    if path.is_symlink() or path.parent.is_symlink() or (root / Path(name).parts[0]).is_symlink():
        raise SystemExit(f"Проверь символическую ссылку: {path}")
    if path.exists():
        (backup / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, backup / name)
for name, data in files.items():
    path = root / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data)
