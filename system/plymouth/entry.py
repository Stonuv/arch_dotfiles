"""Derive a separate systemd-boot entry without changing root or resume."""
from pathlib import Path
import sys


def make_entry(data):
    lines = []
    seen = set()
    for line in data.splitlines():
        parts = line.split(maxsplit=1)
        if len(parts) != 2 or line.lstrip().startswith("#"):
            lines.append(line)
            continue
        key, value = parts
        if key == "initrd" and value != "/initramfs-linux.img":
            lines.append(line)
            continue
        if key in {"title", "linux", "options", "initrd"}:
            if key in seen:
                raise ValueError(f"Повтор поля {key}")
            seen.add(key)
        if key == "title":
            line = "title   Arch Linux · Ayu Mirage"
        elif key == "linux" and value != "/vmlinuz-linux":
            raise ValueError("Ожидалось ядро /vmlinuz-linux")
        elif key == "initrd":
            line = "initrd  /initramfs-linux-ayu.img"
        elif key == "options":
            if "plymouth.enable=0" in value.split():
                raise ValueError("Plymouth отключён в параметрах ядра")
            for option in ("quiet", "splash"):
                if option not in value.split():
                    line += " " + option
        lines.append(line)
    if len(seen) != 4:
        raise ValueError("Ожидалась запись arch.conf для стандартного ядра linux")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    print(make_entry(Path(sys.argv[1]).read_text()), end="")
