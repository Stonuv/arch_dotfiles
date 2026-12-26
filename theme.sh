#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then
    echo "Запусти в сеансе Niri от обычного пользователя без sudo." >&2
    exit 1
fi
schema=org.gnome.desktop.interface
keys=(gtk-theme color-scheme icon-theme cursor-theme cursor-size)
values=(adw-gtk3-dark prefer-dark Papirus-Dark breeze_cursors 24)
for folder in themes/adw-gtk3-dark icons/Papirus-Dark icons/breeze_cursors; do
    [[ -d /usr/share/$folder ]] || { echo "Не найден /usr/share/$folder" >&2; exit 1; }
done
state=${XDG_STATE_HOME:-$HOME/.local/state}/arch-dotfiles
mkdir -p "$state"
restore=$(mktemp "$state/restore-theme.XXXXXXXX")
echo "Для отката: bash \"$restore\""
printf '#!/usr/bin/env bash\nset -e\n' > "$restore"
for key in "${keys[@]}"; do
    old=$(gsettings get "$schema" "$key")
    printf 'gsettings set %q %q %q\n' "$schema" "$key" "$old" >> "$restore"
done
for i in "${!keys[@]}"; do
    gsettings set "$schema" "${keys[i]}" "${values[i]}"
done
