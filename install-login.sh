#!/usr/bin/env bash
# Run from a normal user account. Activation is deferred until the next boot.
set -euo pipefail
cd -- "$(dirname -- "$0")"
fail() { echo "$*" >&2; exit 1; }
(( EUID != 0 )) || fail "Запусти без sudo из учётной записи пользователя Niri."
[[ -d /run/systemd/system ]] || fail "Нужна система с systemd."
[[ $(systemctl get-default) == graphical.target ]] || fail "По умолчанию нужен graphical.target. Настройки не изменены."
manager=/etc/systemd/system/display-manager.service
if [[ -L $manager || -e $manager ]]; then
    [[ $(readlink -f "$manager") == /usr/lib/systemd/system/greetd.service ]] ||
        fail "Другой менеджер входа: $manager. Установка отменена."
fi
[[ -x /usr/bin/niri-session ]] && grep -qx 'Exec=niri-session' /usr/share/wayland-sessions/niri.desktop ||
    fail "Сначала установи и проверь сеанс Niri."
wall=/usr/local/share/backgrounds/arch-dotfiles/mirage.png
src=(system/greetd/config.toml system/greetd/regreet.toml .config/wallpapers/mirage.png)
dst=(/etc/greetd/config.toml /etc/greetd/regreet.toml "$wall")
python3 - <<'PY'
import tomllib
from pathlib import Path
for name in ['config','regreet']:
    tomllib.loads(Path(f'system/greetd/{name}.toml').read_text())
assert Path('.config/wallpapers/mirage.png').read_bytes()[:8] == b'\x89PNG\r\n\x1a\n'
PY
case ${1:-} in
    --packages)
        mapfile -t packages < packages/login.txt
        sudo pacman -Syu --needed "${packages[@]}" ;;
    '') ;;
    *) fail "bash install-login.sh [--packages]" ;;
esac
for cmd in greetd dbus-run-session cage regreet; do
    command -v "$cmd" >/dev/null || fail "Не найден $cmd. Запусти bash install-login.sh --packages"
done
id greeter >/dev/null
sudo -v
for f in "${dst[@]}"; do
    if sudo test -L "$f" || { sudo test -e "$f" && ! sudo test -f "$f"; }; then
        fail "Нестандартный путь: $f"
    fi
done
previous=$(systemctl is-enabled greetd.service || true)
case $previous in enabled|disabled) ;; *) fail "Проверь состояние greetd: $previous" ;; esac
sudo mkdir -p /var/backups
backup=$(sudo mktemp -d /var/backups/arch-greetd.XXXXXXXX)
echo "Резервная копия: $backup"
sudo install -m 700 system/greetd/restore.sh "$backup/restore.sh"
if [[ $previous == enabled ]]; then sudo touch "$backup/enabled"; fi
for f in "${dst[@]}"; do
    if sudo test -f "$f"; then sudo cp -a "$f" "$backup/"; fi
done
echo "Откат: sudo bash $backup/restore.sh"
trap 'echo "Ошибка установки, восстанавливаю настройки." >&2; sudo bash "$backup/restore.sh"' ERR
for i in 2 1 0; do
    sudo install -D -o root -g root -m 644 "${src[i]}" "${dst[i]}"
done
sudo -u greeter test -r "$wall"
sudo -u greeter test -r /etc/greetd/regreet.toml
sudo systemctl enable greetd.service
trap - ERR
echo "При следующей загрузке выбери Niri и введи пароль пользователя."
