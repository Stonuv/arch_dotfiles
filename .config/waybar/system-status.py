"""Feed Waybar CPU and memory usage without starting a process each refresh."""
import json
import time
from pathlib import Path


def cpu():
    with open("/proc/stat") as stats:
        ticks = list(map(int, stats.readline().split()[1:9]))
    return sum(ticks), sum(ticks[3:5])


def temperature():
    for sensor in Path("/sys/class/hwmon").glob("hwmon*"):
        try:
            if (sensor / "name").read_text().strip() in {"k10temp", "coretemp", "zenpower"}:
                return f" · {int((sensor / 'temp1_input').read_text()) / 1000:.0f} °C"
        except (OSError, ValueError):
            continue
    return ""


total, idle = cpu()
time.sleep(0.3)
while True:
    new_total, new_idle = cpu()
    busy = 1 - (new_idle - idle) / max(1, new_total - total)
    total, idle = new_total, new_idle
    with open("/proc/meminfo") as info:
        ram = {k: int(v) for k, v, *_ in map(str.split, info) if k in {"MemTotal:", "MemAvailable:"}}
    size = ram["MemTotal:"] / 2**20
    used = size - ram["MemAvailable:"] / 2**20
    print(json.dumps({
        "text": "",
        "tooltip": f"CPU  {busy:.0%}{temperature()}\nRAM  {used:.1f} / {size:.1f} ГиБ\nОткрыть Btop · Super+M",
        "class": "high" if busy > .9 or used > size * .9 else "normal",
    }), flush=True)
    time.sleep(5)
