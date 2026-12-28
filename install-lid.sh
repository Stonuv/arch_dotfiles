#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID != 0 )); then
    echo "Запусти sudo bash install-lid.sh" >&2
    exit 1
fi
manager=(org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager)
if [[ $(busctl call "${manager[@]}" CanSuspendThenHibernate) != 's "yes"' ]]; then
    echo 'Переход из сна в гибернацию недоступен.' >&2
    exit 1
fi
if [[ $(busctl get-property "${manager[@]}" LidClosed) != 'b false' ]]; then
    echo 'Открой крышку ноутбука перед установкой.' >&2
    exit 1
fi
lid=/etc/systemd/logind.conf.d/80-arch-dotfiles-lid.conf
sleep_conf=/etc/systemd/sleep.conf.d/80-arch-dotfiles-hibernate.conf
install -d /var/backups
backup=$(mktemp -d /var/backups/arch-lid.XXXXXXXX)
for path in "$lid" "$sleep_conf"; do
    if [[ -L $path || ( -e $path && ! -f $path ) ]]; then
        echo "Проверь $path" >&2
        exit 1
    fi
    if [[ -f $path ]]; then cp -p "$path" "$backup/"; fi
done
cat > "$backup/restore.sh" <<'RESTORE'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for path in /etc/systemd/logind.conf.d/80-arch-dotfiles-lid.conf /etc/systemd/sleep.conf.d/80-arch-dotfiles-hibernate.conf; do
    if [[ -f ${path##*/} ]]; then cp -p "${path##*/}" "$path"; else rm -f "$path"; fi
done
systemctl reload systemd-logind
RESTORE
echo "Откат: sudo bash $backup/restore.sh"
trap 'bash "$backup/restore.sh"' ERR
install -Dm644 "system/sleep/${sleep_conf##*/}" "$sleep_conf"
install -Dm644 "system/logind/${lid##*/}" "$lid"
systemctl reload systemd-logind
for pair in HandleLidSwitch=suspend-then-hibernate HandleLidSwitchExternalPower=suspend HandleLidSwitchDocked=ignore; do
    value=$(busctl get-property "${manager[@]}" "${pair%=*}")
    echo "${pair%=*} $value"
    test "$value" = "s \"${pair#*=}\""
done
trap - ERR
echo "Настройки применены. Откат: sudo bash $backup/restore.sh"
