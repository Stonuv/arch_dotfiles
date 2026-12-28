#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then echo 'Запусти без sudo.' >&2; exit 1; fi
dir=${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/ayu/opt
mkdir -p "$dir"
tmp=$(mktemp -d "$dir/.install.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

install_plugin() {
    local repo=$1 rev=$2 name=${1##*/}
    if [[ -e "$dir/$name" ]]; then
        [[ $(git -C "$dir/$name" rev-parse HEAD) == "$rev" ]] ||
            { echo "Проверь установленную версию $dir/$name" >&2; exit 1; }
        return
    fi
    git init -q "$tmp/$name"
    git -C "$tmp/$name" remote add origin "https://github.com/$repo.git"
    git -C "$tmp/$name" fetch -q --depth=1 origin "$rev"
    git -C "$tmp/$name" checkout -q --detach "$rev"
    mv -T "$tmp/$name" "$dir/$name"
}
install_plugin MunifTanjim/nui.nvim a2ef3bb6d871dc920af900fd653b8338f3339920
install_plugin m4xshen/hardtime.nvim 721a75b9a0c2eb1fb811d34507708ee315cb04eb
install_plugin ThePrimeagen/vim-be-good 0ae3de14eb8efc6effe7704b5e46495e91931cc5
install_plugin szymonwilczek/vim-be-better 60e0214598d9d0bac8253e8b53a72eace4af92d3
echo 'Открой новый Neovim. Режим обучения переключается через Space, затем m.'
