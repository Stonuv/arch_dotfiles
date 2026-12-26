#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
[[ $EUID == 0 && $PWD == /var/backups/arch-greetd.* ]] || exit 1
if [[ ! -f enabled ]]; then systemctl disable greetd.service; fi
for path in /etc/greetd/{config,regreet}.toml /usr/local/share/backgrounds/arch-dotfiles/mirage.png; do
    name=${path##*/}
    if [[ -f $name ]]; then
        cp -a "$name" "$path"
    elif [[ -f $path ]]; then
        mv "$path" "./installed-$name"
    fi
done
echo "Прежняя конфигурация восстановлена. Перезагрузи компьютер."
