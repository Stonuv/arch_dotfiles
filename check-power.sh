#!/usr/bin/env bash
set -u
echo '=== Профили ==='
powerprofilesctl list
echo '=== Режимы сна и возможность гибернации ==='
cat /sys/power/state /sys/power/mem_sleep
manager=(org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager)
for method in CanHibernate CanSuspendThenHibernate; do
    printf '%s: ' "$method"
    busctl call "${manager[@]}" "$method"
done
echo '=== Swap и устройство восстановления ==='
swapon --show
printf 'resume: '; cat /sys/power/resume
lsblk -o NAME,MAJ:MIN,SIZE,FSTYPE
echo '=== Настройки крышки и блокировка ==='
for key in HandleLidSwitch HandleLidSwitchExternalPower HandleLidSwitchDocked Docked OnExternalPower; do
    printf '%s: ' "$key"
    busctl get-property "${manager[@]}" "$key"
done
systemd-analyze cat-config systemd/sleep.conf | grep -E '^[[:space:]]*Hibernate(DelaySec|OnACPower)=' || echo 'Таймер гибернации по умолчанию'
systemd-inhibit --list --no-pager
pgrep -xu "$UID" swayidle >/dev/null && echo 'swayidle запущен' || echo 'swayidle не запущен'
