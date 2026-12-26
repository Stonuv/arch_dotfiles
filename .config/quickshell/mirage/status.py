"""Read the controls while the panel is open. Missing devices stay disabled."""
import json
import os
from pathlib import Path
import subprocess
import sys


def read(*cmd):
    try:
        return subprocess.check_output(cmd, text=True, timeout=1,
            stderr=subprocess.DEVNULL, env=dict(os.environ, LC_ALL="C")).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


sink = read("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")
source = read("wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@")
light = read("brightnessctl", "-c", "backlight", "-m").split(",")
battery = next(Path("/sys/class/power_supply").glob("BAT*/capacity"), None)
wifi = read("nmcli", "radio", "wifi")
bt = read("bluetoothctl", "show")
modes = read("makoctl", "mode").splitlines()
proxy = Path(__file__).resolve().parents[2] / "waybar/socks-status.py"
status = read(sys.executable, str(proxy), "10808")
print(json.dumps(dict(
    proxy=bool(status) and json.loads(status)["class"] == "ready",
    volume=round(float(sink.split()[1]) * 100) if sink.startswith("Volume:") else -1,
    muted="[MUTED]" in sink,
    mic=bool(source) and "[MUTED]" not in source,
    hasMic=bool(source),
    brightness=int(light[3].rstrip("%")) if len(light) >= 4 else -1,
    battery=battery.read_text().strip() + "%" if battery else "",
    wifi=wifi == "enabled", hasWifi=bool(wifi),
    bluetooth="Powered: yes" in bt, hasBluetooth="Powered:" in bt,
    quiet="do-not-disturb" in modes, hasMako=bool(modes),
    profile=read("powerprofilesctl", "get"),
)))
