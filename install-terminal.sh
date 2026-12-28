#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then
    echo "Запусти от обычного пользователя без sudo." >&2
    exit 1
fi
cd -- "$(dirname -- "$0")"
case ${1:-} in
    --packages)
        mapfile -t packages < packages/terminal.txt
        sudo pacman -Syu --needed "${packages[@]}"
        ;;
    '') ;;
    *) echo "Usage: bash install-terminal.sh [--packages]" >&2; exit 2 ;;
esac
for app in nvim zsh starship fastfetch alacritty btop; do
    command -v "$app" >/dev/null || { echo "Не установлен $app. Запусти bash install-terminal.sh --packages" >&2; exit 1; }
done
target=${XDG_CONFIG_HOME:-$HOME/.config}
rc=${ZDOTDIR:-$HOME}/.zshrc
line='source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/arch-dotfiles.zsh"'
files=(nvim/init.lua nvim/colors/ayu.lua nvim/lua/ayu_start.lua nvim/lua/ayu_training.lua btop/btop.conf btop/themes/ayu-mirage.theme alacritty/alacritty.toml fastfetch/config.jsonc starship.toml zsh/arch-dotfiles.zsh)
if [[ ! -e $target/ayu/palette.json ]]; then files+=(ayu/palette.json); fi
zsh -n .config/zsh/arch-dotfiles.zsh
for path in "$rc" "${files[@]/#/$target/}"; do
    if [[ -L $path || -L ${path%/*} || ( -e $path && ! -f $path ) ]]; then
        echo "Проверь путь или символическую ссылку: $path" >&2
        exit 1
    fi
done
mkdir -p "$target"
backup=$(mktemp -d "$target/arch-terminal-backup.XXXXXXXX")
echo "Резервная копия: $backup"
if [[ -f $rc ]]; then cp -p "$rc" "$backup/.zshrc"; fi
for file in "${files[@]}"; do
    if [[ -f $target/$file ]]; then
        mkdir -p "$backup/${file%/*}"
        cp -p "$target/$file" "$backup/$file"
    fi
done
for file in "${files[@]}"; do
    install -Dm644 ".config/$file" "$target/$file"
done
if [[ ! -f $rc ]] || ! grep -Fxq "$line" "$rc"; then
    printf '\n%s\n' "$line" >> "$rc"
fi
echo 'Открой Alacritty, выполни zsh, затем ff.'
