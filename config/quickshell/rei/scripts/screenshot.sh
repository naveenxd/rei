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

fail() {
    echo "screenshot.sh: $1" >&2
    command -v notify-send >/dev/null && notify-send -a Screenshot "Screenshot failed" "$1"
    exit 1
}

region_slurp_grim() {
    local err geo rc
    command -v slurp >/dev/null || fail "slurp is not installed"
    command -v grim >/dev/null || fail "grim is not installed"
    err="$(mktemp)"
    geo="$(slurp 2>"$err")"; rc=$?
    if [ $rc -ne 0 ]; then
        local msg; msg="$(tr '\n' ' ' < "$err" | sed 's/ *$//')"
        rm -f "$err"
        if [ -z "$msg" ] || echo "$msg" | grep -qi 'cancel'; then exit 0; fi
        fail "$msg"
    fi
    if ! grim -g "$geo" "$file" 2>"$err"; then
        local msg; msg="$(tr '\n' ' ' < "$err" | sed 's/ *$//')"
        rm -f "$err" "$file"
        fail "${msg:-grim failed}"
    fi
    rm -f "$err"
}

case "${1:-}" in
    screen)
        command -v grim >/dev/null || fail "grim is not installed"
        command -v hyprctl >/dev/null || fail "hyprctl is not installed"
        command -v jq >/dev/null || fail "jq is not installed"
        mon="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor // empty' 2>/dev/null)"
        [ -n "$mon" ] || fail "No active monitor found"
        grim -o "$mon" "$file" || fail "grim failed" ;;
    region)
        pgrep -u "$USER" -x slurp >/dev/null && exit 0 # one selection at a time
        if command -v hyprshot >/dev/null; then
            err="$(mktemp)"
            if hyprshot --freeze --mode region --silent --raw > "$file.part" 2>"$err" && [ -s "$file.part" ]; then
                mv -f "$file.part" "$file"
                rm -f "$err"
            else
                msg="$(tr '\n' ' ' < "$err" | sed 's/ *$//')"
                rm -f "$file.part" "$err"
                if echo "$msg" | grep -qiE 'unknown|unrecognized|invalid option'; then
                    region_slurp_grim
                elif [ -z "$msg" ] || echo "$msg" | grep -qi 'cancel'; then
                    exit 0
                else
                    fail "$msg"
                fi
            fi
        else
            region_slurp_grim
        fi ;;
    *) echo "usage: screenshot.sh screen|region" >&2; exit 2 ;;
esac

command -v wl-copy >/dev/null || fail "wl-copy is not installed"
wl-copy --type image/png < "$file" || fail "wl-copy failed"
"$(dirname "$0")/thumbs.sh" "$file" >/dev/null
# "--": without it qs reads "show" as its own `ipc show` subcommand.
qs -c rei ipc call -- screenshot show "$file" >/dev/null 2>&1 || true
