#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID != 0 )); then
    echo "Запусти sudo bash install-boot.sh" >&2
    exit 1
fi
umask 022
for app in plymouth-set-default-theme mkinitcpio lsinitcpio rsvg-convert python3 bootctl; do
    command -v "$app" >/dev/null || { echo "Не установлен $app" >&2; exit 1; }
done
mountpoint -q /boot
bootctl --esp-path=/boot is-installed
source_entry=/boot/loader/entries/arch.conf
entry=/boot/loader/entries/arch-ayu.conf
preset=/etc/mkinitcpio.d/linux.preset
image=/boot/initramfs-linux-ayu.img
theme=/usr/share/plymouth/themes/ayu-mirage
conf=/etc/plymouth/plymouthd.conf
for file in "$source_entry" "$preset" "$conf" /boot/vmlinuz-linux /boot/initramfs-linux.img; do
    [[ -s $file ]] || { echo "Не найден $file" >&2; exit 1; }
done
for file in "$entry" "$theme" "$image"; do
    [[ ! -e $file && ! -L $file ]] || { echo "Уже существует $file" >&2; exit 1; }
done
if grep -q 'ayu' "$preset" || ! grep -Eq '^ALL_kver="/boot/vmlinuz-linux"' "$preset"; then
    echo "Проверь $preset" >&2
    exit 1
fi
(( $(df -B1 --output=avail /boot | tail -1) > 268435456 )) || { echo "Недостаточно места в /boot" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
python3 -I system/plymouth/entry.py "$source_entry" > "$work/entry"
python3 -I system/plymouth/render.py "$work/ayu-mirage"
install -d /var/backups
backup=$(mktemp -d /var/backups/arch-ayu-boot.XXXXXXXX)
echo "Откат: sudo bash $backup/restore.sh"
cp -p "$preset" "$conf" "$source_entry" "$backup/"
install -m700 system/plymouth/restore.sh "$backup/restore.sh"
cat > "$backup/extra" <<'PRESET'

# Ayu Mirage: keep the standard initramfs as a separate boot option.
PRESETS+=(ayu)
ayu_image="/boot/initramfs-linux-ayu.img"
ayu_options="-A plymouth"
PRESET
trap 'rc=$?; trap - ERR INT TERM; bash "$backup/restore.sh"; exit "$rc"' ERR INT TERM
if [[ -L /usr/share/plymouth/themes/default.plymouth ]]; then
    cp -P /usr/share/plymouth/themes/default.plymouth "$backup/"
fi
cp -r "$work/ayu-mirage" "$theme"
plymouth-set-default-theme ayu-mirage
mkinitcpio -k /boot/vmlinuz-linux -A plymouth -g "$image"
lsinitcpio "$image" > "$work/list"
grep -q 'themes/ayu-mirage/throbber-0030.png' "$work/list"
grep -q 'plymouth/two-step.so' "$work/list"
grep -q 'plymouth-start.service' "$work/list"
cat "$backup/extra" >> "$preset"
bash -n "$preset"
install -m644 "$work/entry" "$entry"
trap - ERR INT TERM
echo "Готово. Для разовой проверки: sudo bootctl set-oneshot arch-ayu.conf"
echo "Откат: sudo bash $backup/restore.sh"
