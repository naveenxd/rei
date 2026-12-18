#!/usr/bin/env bash
# wallpaper.sh IMAGE             Set the wallpaper, retheme everything (matugen), remember it.
# wallpaper.sh --restore         Re-apply the remembered wallpaper (autostart). No retheme.
# wallpaper.sh --mode dark|light Switch the color mode and retheme from the current wallpaper.
# wallpaper.sh --scheme TYPE     Switch the matugen scheme (scheme-content, scheme-tonal-spot, ...) and retheme.
# wallpaper.sh --palette         Generate a palette without a wallpaper (first boot fallback).
# Backend: first available of awww, swww, hyprpaper, swaybg. Its daemon is started if needed.
set -euo pipefail
umask 077 # wallpaper path and palette are this user's
cache="$HOME/.cache/rei"
state="$cache/current_wallpaper"
mkdir -p "$cache"
mode="$(cat "$cache/mode" 2>/dev/null || echo dark)"
scheme="$(cat "$cache/scheme" 2>/dev/null || echo scheme-content)"

warn() { echo "wallpaper.sh: $1" >&2; command -v notify-send >/dev/null && notify-send -a Wallpaper "Wallpaper" "$1"; return 0; }
retheme() { # retheme IMAGE-or-empty
    command -v matugen >/dev/null || { warn "matugen is not installed: colors not updated"; return 1; }
    local cfg_dir
    cfg_dir="$(dirname "$(realpath "$0")")"
    if [ -n "$1" ]; then
        matugen image "$1" -t "$scheme" -m "$mode" --source-color-index 0 -q || { warn "matugen failed on $1: colors not updated"; return 1; }
        if [ "$scheme" = "scheme-monochrome" ] && [ -r "$cfg_dir/terminal.toml" ]; then
            matugen image "$1" -c "$cfg_dir/terminal.toml" -t scheme-tonal-spot -m "$mode" --source-color-index 0 -q || true
        fi
        local ps; ps="$(cat "$cache/prompt-style" 2>/dev/null || echo minimal)"
        [ -x "$HOME/.config/quickshell/rei/scripts/prompt-set.sh" ] && "$HOME/.config/quickshell/rei/scripts/prompt-set.sh" "$ps" || true
    else
        matugen color hex "#808080" -t scheme-monochrome -m "$mode" -q # no wallpaper: neutral greys
    fi
}

case "${1:-}" in
    --palette) retheme ""; exit 0 ;;
    --mode)
        [[ "${2:-}" =~ ^(dark|light)$ ]] || { echo "usage: wallpaper.sh --mode dark|light" >&2; exit 1; }
        mode="$2"; printf '%s\n' "$mode" > "$cache/mode"
        img="$(cat "$state" 2>/dev/null || true)"
        if [ -f "$img" ]; then retheme "$img"; else retheme ""; fi
        # GTK/Qt light-dark, icon variant (restarts the shell if its icons change).
        "$HOME/.config/quickshell/rei/scripts/look.sh" apply
        exit 0 ;;
    --scheme)
        [[ "${2:-}" =~ ^scheme-[a-z-]+$ ]] || { echo "usage: wallpaper.sh --scheme scheme-NAME" >&2; exit 1; }
        scheme="$2"; printf '%s\n' "$scheme" > "$cache/scheme"
        img="$(cat "$state" 2>/dev/null || true)"
        if [ -f "$img" ]; then retheme "$img"; else retheme ""; fi
        REI_NO_RESTART=1 "$HOME/.config/quickshell/rei/scripts/look.sh" apply || true
        exit 0 ;;
    --restore)
        [ -s "$state" ] || { retheme ""; exit 0; } # also replaces a palette from an older default
        img="$(cat "$state")"
        [ -r "$img" ] || { warn "saved wallpaper $img is missing: using the default colors"; retheme ""; exit 0; }
        do_retheme=false
        # Templates updated since the last palette (new rei version): regenerate the colors.
        tpl="$(dirname "$(realpath "$0")")/templates"
        if [ ! -f "$cache/colors.json" ] || [ -n "$(find "$tpl" -newer "$cache/colors.json" 2>/dev/null | head -1)" ]; then
            do_retheme=true
        fi ;;
    *)
        [ -f "${1:-}" ] || { echo "usage: wallpaper.sh IMAGE | --restore | --mode dark|light | --palette" >&2; exit 1; }
        [ -r "$1" ] || { echo "wallpaper.sh: cannot read $1" >&2; exit 1; } # keep the old one, not a blank screen
        img="$(realpath -s "$1")" # keep symlinks: the picker lists paths through them
        do_retheme=true ;;
esac

daemon() { # daemon NAME [ARGS...]: start NAME detached unless it already runs
    pgrep -u "$USER" -x "$1" >/dev/null || { setsid -f "$@" >/dev/null 2>&1; sleep 0.5; }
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
    old="$(pgrep -u "$USER" -x swaybg || true)"
    setsid -f swaybg -m fill -i "$img" >/dev/null 2>&1
    sleep 0.3
    [ -n "$old" ] && kill $old
else
    echo "wallpaper.sh: no wallpaper backend found (awww, swww, hyprpaper, swaybg)" >&2
fi

printf '%s\n' "$img" > "$state"
ln -sfn "$img" "$cache/lock-wallpaper" # hyprlock background
if $do_retheme; then
    retheme "$img"
    REI_NO_RESTART=1 "$HOME/.config/quickshell/rei/scripts/look.sh" apply || true
fi
