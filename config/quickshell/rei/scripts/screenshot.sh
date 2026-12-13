#!/usr/bin/env bash
# screenshot.sh screen|region
# Saves a screenshot to ~/Pictures/Screenshots (screen = the focused monitor, region = a selection on
# the frozen screen), copies it to the clipboard and shows the shell's screenshot toast. The toast's
# thumbnail is made here by thumbs.sh, so the shell never decodes the full-size image.
set -u
dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$dir"
name="Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png"
file="$dir/$name"

case "${1:-}" in
    screen) grim -o "$(hyprctl activeworkspace -j | jq -r '.monitor')" "$file" || exit 1 ;;
    region)
        pgrep -u "$USER" -x slurp >/dev/null && exit 0 # one selection at a time
        if hyprshot --freeze --mode region --silent --raw > "$file.part" && [ -s "$file.part" ]; then
            mv -f "$file.part" "$file"
        else
            rm -f "$file.part"; exit 0 # cancelled
        fi ;;
    *) echo "usage: screenshot.sh screen|region" >&2; exit 2 ;;
esac

wl-copy --type image/png < "$file"
"$(dirname "$0")/thumbs.sh" "$file" >/dev/null
# "--": without it qs reads "show" as its own `ipc show` subcommand.
qs -c rei ipc call -- screenshot show "$file" >/dev/null 2>&1 || true
