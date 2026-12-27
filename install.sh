#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then
    echo "Запусти от пользователя графического сеанса без sudo." >&2
    exit 1
fi
cd -- "$(dirname -- "$0")"
target=${XDG_CONFIG_HOME:-"$HOME/.config"}
files=(ayu/wallpaper.py quickshell/wallpapers/shell.qml quickshell/wallpapers/toggle.sh ayu/theme.py ayu/palette.json wallpapers/dark.png wallpapers/light.png quickshell/mirage/shell.qml quickshell/mirage/status.py quickshell/mirage/toggle.sh clipboard/menu.sh swayosd/config.toml swayosd/style.css waybar/config.jsonc waybar/style.css waybar/socks-status.py waybar/system-status.py fuzzel/fuzzel.ini mako/config wallpapers/mirage.png swaylock/config swayidle/config niri/power.sh niri/config.kdl)
python3 -c "import emoji" || { echo "Не установлен python-emoji" >&2; exit 1; }
for app in ffmpeg thunar quickshell cliphist wl-copy wl-paste notify-send niri swayosd-client swayosd-server waybar fuzzel mako swaybg swayidle swaylock python3 gtk-launch; do
    command -v "$app" >/dev/null || { echo "Не установлен $app" >&2; exit 1; }
done
XDG_CONFIG_HOME="$PWD/.config" niri validate
for file in "${files[@]}"; do
    [[ -f .config/$file && ! -d $target/$file ]] || exit 1
    if [[ -L $target/${file%/*} || -L $target/$file ]]; then
        echo "Проверь символическую ссылку в $target/$file" >&2
        exit 1
    fi
done
mkdir -p "$target"
backup=$(mktemp -d "$target/arch-dotfiles-backup.XXXXXXXX")
echo "Резервная копия: $backup"
for file in "${files[@]}"; do
    if [[ -f $target/$file ]]; then
        mkdir -p "$backup/${file%/*}"
        cp -p "$target/$file" "$backup/$file"
    fi
done
for file in "${files[@]}"; do
    install -Dm644 ".config/$file" "$target/$file"
done
