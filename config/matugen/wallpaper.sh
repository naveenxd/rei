#!/usr/bin/env bash
# wallpaper.sh IMAGE      Set the wallpaper, retheme everything (matugen), remember it.
# wallpaper.sh --restore  Re-apply the remembered wallpaper (autostart). The palette is already cached.
# Backend: first available of awww, swww, hyprpaper, swaybg. Its daemon is started if needed.
set -euo pipefail
state="$HOME/.cache/rei/current_wallpaper"
mkdir -p "$HOME/.cache/rei"

if [ "${1:-}" = "--restore" ]; then
    [ -s "$state" ] || exit 0
    img="$(cat "$state")"
    [ -f "$img" ] || exit 0
    retheme=false
else
    [ -f "${1:-}" ] || { echo "usage: wallpaper.sh IMAGE | --restore" >&2; exit 1; }
    img="$(realpath "$1")"
    retheme=true
fi

daemon() { # daemon NAME [ARGS...]: start NAME detached unless it already runs
    pgrep -x "$1" >/dev/null || { setsid -f "$@" >/dev/null 2>&1; sleep 0.5; }
}

if command -v awww >/dev/null; then
    daemon awww-daemon
    awww img "$img" --transition-type fade --transition-duration 1
elif command -v swww >/dev/null; then
    daemon swww-daemon
    swww img "$img" --transition-type fade --transition-duration 1
elif command -v hyprpaper >/dev/null; then
    daemon hyprpaper
    hyprctl hyprpaper wallpaper ",$img" >/dev/null
elif command -v swaybg >/dev/null; then
    # Start the new one before killing the old one, so there is no blank frame.
    old="$(pgrep -x swaybg || true)"
    setsid -f swaybg -m fill -i "$img" >/dev/null 2>&1
    sleep 0.3
    [ -n "$old" ] && kill $old
else
    echo "wallpaper.sh: no wallpaper backend found (awww, swww, hyprpaper, swaybg)" >&2
fi

printf '%s\n' "$img" > "$state"
if $retheme; then
    matugen image "$img" -m dark --source-color-index 0 -q
fi
