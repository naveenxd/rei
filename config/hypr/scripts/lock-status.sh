#!/usr/bin/env bash
# Status lines for hyprlock labels (hyprlock.conf). With nothing to say it prints an invisible
# character: hyprlock draws a stray 1px line for an empty label.
#   lock-status.sh attempts   failed attempts / lockout countdown (pam_faillock)
#   lock-status.sh caps       "Caps Lock is on"
#   lock-status.sh battery    glyph and percent, if there is a battery
#   lock-status.sh name       display name from Settings (~/.config/rei/shell.json), else $USER
#   lock-status.sh initial    its first letter, when there is no profile picture
name() { n="$(jq -r '.displayName // empty' "$HOME/.config/rei/shell.json" 2>/dev/null || true)"; echo "${n:-$USER}"; }
case "${1:-}" in
name) name; exit ;;
initial) # only without a picture (hyprlock draws labels above images)
    [ -f "$HOME/.config/rei/avatar.png" ] || { name | cut -c1 | tr '[:lower:]' '[:upper:]'; exit; } ;;
attempts)
    conf=/etc/security/faillock.conf
    deny=$(sed -n 's/^[[:space:]]*deny[[:space:]]*=[[:space:]]*\([0-9]*\).*/\1/p' "$conf" 2>/dev/null | tail -1)
    unlock=$(sed -n 's/^[[:space:]]*unlock_time[[:space:]]*=[[:space:]]*\([0-9]*\).*/\1/p' "$conf" 2>/dev/null | tail -1)
    deny=${deny:-3} unlock=${unlock:-600}
    now=$(date +%s) count=0 last=0
    # faillock prints one "YYYY-MM-DD HH:MM:SS TYPE ... V" row per recorded failure; V = still valid.
    while read -r d t _ rest; do
        [[ "$d" =~ ^[0-9]{4}- && "$rest" == *V ]] || continue
        ts=$(date -d "$d $t" +%s 2>/dev/null) || continue
        (( now - ts < unlock )) || continue
        count=$((count + 1)); (( ts > last )) && last=$ts
    done < <(faillock --user "$USER" 2>/dev/null)
    if (( count >= deny && deny > 0 )); then
        left=$(( last + unlock - now ))
        printf '󰌾  Too many attempts. Try again in %d:%02d\n' $((left / 60)) $((left % 60)); exit
    elif (( count > 0 )); then
        n=$(( deny - count ))
        printf '%d failed attempt%s, %d left before a %d min lockout\n' "$count" "$([ "$count" = 1 ] || echo s)" "$n" $((unlock / 60)); exit
    fi ;;
caps)
    for led in /sys/class/leds/*::capslock/brightness; do
        [ "$(cat "$led" 2>/dev/null)" -gt 0 ] 2>/dev/null && { echo '󰪛  Caps Lock is on'; exit; }
    done ;;
battery)
    for b in /sys/class/power_supply/*; do
        [ "$(cat "$b/type" 2>/dev/null)" = Battery ] && [ -r "$b/capacity" ] || continue
        c=$(cat "$b/capacity"); s=$(cat "$b/status")
        [ "$s" = Charging ] && g=󰂄 || g=󰁹
        echo "$g  $c%"; exit
    done ;;
pill)
    layout="$(hyprctl -j devices 2>/dev/null | jq -r '.keyboards[] | select(.main == true) | .active_keymap' 2>/dev/null | head -n 1 || true)"
    out="󰌌  ${layout:-English}"
    if command -v playerctl >/dev/null; then
        t="$(playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null || true)"
        t="${t# — }"
        t="${t% — }"
        if [ -n "$t" ]; then
            [ "${#t}" -gt 44 ] && t="${t:0:43}…"
            out="$out   •   󰎈  $t"
        fi
    fi
    printf '%s\n' "$out"; exit ;;
esac
printf '<span alpha="1">.</span>\n' 
