#!/usr/bin/env bash
set -uo pipefail

info() { notify-send "Питание" "$1" || printf '%s\n' "$1" >&2; }
pick() {
    local prompt=$1
    shift
    printf '%s\n' "$@" | fuzzel --dmenu --lines "$#" --prompt "$prompt › "
}
profiles() {
    local list current name choice
    local -a options=()
    local -A modes=([power-saver]="Экономия" [balanced]="Баланс" [performance]="Производительность")
    if ! list=$(powerprofilesctl list) || ! current=$(powerprofilesctl get); then
        info "Проверь powerprofilesctl и службу профилей."
        return 1
    fi
    for name in power-saver balanced performance; do
        if grep -Eq "^[* ]+$name:" <<< "$list"; then
            options+=("${modes[$name]}")
        fi
    done
    if (( ! ${#options[@]} )); then info "Нет доступных профилей"; return 1; fi
    choice=$(pick "${modes[$current]:-$current}" "${options[@]}") || return 0
    for name in power-saver balanced performance; do
        if [[ $choice == "${modes[$name]}" ]]; then
            if powerprofilesctl set "$name"; then info "$choice"; else info "Не удалось изменить профиль"; return 1; fi
            return
        fi
    done
}
if [[ ${1:-} == profiles ]]; then profiles; exit $?; fi
choice=$(pick "Питание" "Заблокировать" "Профиль питания" "Сон" "Гибернация" "Выйти из Niri" "Перезагрузить" "Выключить") || exit 0
case $choice in
    Заблокировать) exec swaylock ;;
    "Профиль питания") profiles; exit $? ;;
    Сон) action=suspend ;;
    Гибернация) action=hibernate ;;
    "Выйти из Niri") exec niri msg action quit ;;
    Перезагрузить) action=reboot ;;
    Выключить) action=poweroff ;;
    *) exit 0 ;;
esac
if [[ $action == poweroff || $action == reboot || $action == hibernate ]]; then
    answer=$(pick "$choice?" "Отмена" "Подтвердить") || exit 0
    [[ $answer == Подтвердить ]] || exit 0
fi
if [[ $action == suspend || $action == hibernate ]]; then
    if ! swaylock -f; then info "Не удалось заблокировать экран. Действие отменено."; exit 1; fi
fi
if ! systemctl "$action"; then info "Сбой операции: $choice. Проверь журнал systemd."; exit 1; fi
