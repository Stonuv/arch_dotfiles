#!/usr/bin/env bash
set -u
echo '=== Профили ==='
powerprofilesctl list
echo '=== Режимы сна и возможность гибернации ==='
cat /sys/power/state /sys/power/mem_sleep
busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanHibernate
echo '=== Swap и устройство восстановления ==='
swapon --show
printf 'resume: '; cat /sys/power/resume
lsblk -o NAME,MAJ:MIN,SIZE,FSTYPE
echo '=== Настройки крышки и блокировка ==='
systemd-analyze cat-config systemd/logind.conf | grep -E '^[[:space:]]*HandleLidSwitch' || echo 'Нет явных настроек крышки'
systemd-inhibit --list --no-pager
pgrep -xu "$UID" swayidle >/dev/null && echo 'swayidle запущен' || echo 'swayidle не запущен'
