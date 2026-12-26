#!/bin/bash
set -eu
umask 077
db="${XDG_RUNTIME_DIR:?}/arch-cliphist.db"
history_cmd() { cliphist -db-path "$db" -max-items 50 "$@"; }
case "$1" in
    watch) exec wl-paste --type text --watch bash "$0" store ;;
    store)
        [[ ${CLIPBOARD_STATE:-data} == data ]] || exit 0
        history_cmd store ;;
    list)
        entries=$(history_cmd list 2>/dev/null || true)
        if [[ -z $entries ]]; then
            notify-send "Буфер обмена" "История пуста"
            exit 0
        fi
        choice=$(fuzzel --dmenu --only-match --with-nth=2 --prompt="История › " <<< "$entries") || exit 0
        [[ $choice == *$'\t'* ]] || exit 0
        tmp=$(mktemp "$XDG_RUNTIME_DIR/clip.XXXXXXXX")
        trap 'rm -f "$tmp"' EXIT
        history_cmd decode <<< "$choice" > "$tmp"
        wl-copy --type text/plain < "$tmp" ;;
    clear)
        choice=$(printf 'Отмена\nОчистить историю\n' | fuzzel --dmenu --only-match --prompt="История › ") || exit 0
        [[ $choice == 'Очистить историю' ]] || exit 0
        if [[ -f $db ]]; then history_cmd wipe; fi
        notify-send "Буфер обмена" "История очищена" ;;
    emoji)
        choice=$(python - <<'PY' | fuzzel --dmenu --only-match --prompt="Эмодзи › "
import emoji
emoji.config.load_language("ru")
for icon, info in emoji.EMOJI_DATA.items():
    if info["status"] == emoji.STATUS["fully_qualified"]:
        names = [info[k].strip(":").replace("_", " ") for k in ("ru", "en") if k in info]
        print(icon, *names)
PY
        ) || exit 0
        [[ $choice == *" "* ]] || exit 0
        printf %s "${choice%% *}" | wl-copy --type text/plain ;;
esac
