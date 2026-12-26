#!/usr/bin/env bash
set -euo pipefail
(( EUID == 0 ))
cd -- "$(dirname -- "$0")"
[[ ! -e restored ]] || { echo "Откат уже выполнен"; exit 0; }
mountpoint -q /boot
preset=/etc/mkinitcpio.d/linux.preset
if ! cmp -s linux.preset "$preset" && ! cat linux.preset extra | cmp -s - "$preset"; then
    echo "Файл $preset изменён. Проверь отличия от $PWD/linux.preset перед откатом." >&2
    exit 1
fi
cp -p linux.preset "$preset"
cp -p plymouthd.conf /etc/plymouth/plymouthd.conf
if [[ -L default.plymouth ]]; then cp -P default.plymouth /usr/share/plymouth/themes/; fi
rm -f /boot/loader/entries/arch-ayu.conf /boot/initramfs-linux-ayu.img
rm -rf /usr/share/plymouth/themes/ayu-mirage
touch restored
echo "Вариант Ayu Mirage удалён. Исходная запись arch.conf сохранена."
