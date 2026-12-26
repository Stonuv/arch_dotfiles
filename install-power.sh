#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID == 0 )); then echo 'Запусти без sudo на ноутбуке.' >&2; exit 1; fi
if [[ ! -d /run/systemd/system ]]; then echo 'Нужна система с systemd.' >&2; exit 1; fi
for app in tlp tlp-pd tuned tuned-ppd auto-cpufreq system76-power laptop-mode-tools; do
    if pacman -Qq "$app" &>/dev/null || systemctl is-active --quiet "$app.service" || systemctl is-enabled --quiet "$app.service" 2>/dev/null; then
        echo "Обнаружен $app. Сохраняю текущую схему питания без изменений." >&2
        exit 1
    fi
done
mapfile -t packages < packages/power.txt
sudo pacman -Syu --needed "${packages[@]}"
sudo systemctl enable --now power-profiles-daemon.service
powerprofilesctl list
