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
    local err geo rc tmp_full="" mon="" mon_info=""
    command -v slurp >/dev/null || fail "slurp is not installed"
    command -v grim >/dev/null || fail "grim is not installed"
    err="$(mktemp)"

    # Freeze the active monitor BEFORE slurp steals focus (keeps Launcher / Control Center / popups).
    qs -c rei ipc call -- screenshot hold true >/dev/null 2>&1 || true
    trap 'qs -c rei ipc call -- screenshot hold false >/dev/null 2>&1 || true' EXIT
    if command -v magick >/dev/null && command -v hyprctl >/dev/null && command -v jq >/dev/null; then
        mon="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor // empty' 2>/dev/null)"
        if [ -n "$mon" ]; then
            mon_info="$(hyprctl monitors -j 2>/dev/null | jq -r --arg m "$mon" '.[] | select(.name == $m) | "\(.x) \(.y) \(.scale)"' 2>/dev/null)"
            tmp_full="$(mktemp --suffix=.ppm)"
            grim -o "$mon" -t ppm "$tmp_full" 2>/dev/null || { rm -f "$tmp_full"; tmp_full=""; }
        fi
    fi

    geo="$(slurp 2>"$err")"; rc=$?
    if [ $rc -ne 0 ]; then
        local msg; msg="$(tr '\n' ' ' < "$err" | sed 's/ *$//')"
        rm -f "$err" "$tmp_full"
        if [ -z "$msg" ] || echo "$msg" | grep -qi 'cancel'; then exit 0; fi
        fail "$msg"
    fi

    if [ -n "$tmp_full" ] && [ -n "$mon_info" ]; then
        local mx my mscale crop
        read -r mx my mscale <<< "$mon_info"
        crop="$(awk -v g="$geo" -v mx="$mx" -v my="$my" -v s="$mscale" 'BEGIN {
            split(g, a, /[ ,x]+/);
            cx = int((a[1] - mx) * s + 0.5);
            cy = int((a[2] - my) * s + 0.5);
            cw = int(a[3] * s + 0.5);
            ch = int(a[4] * s + 0.5);
            if (cx < 0) cx = 0;
            if (cy < 0) cy = 0;
            printf "%dx%d+%d+%d", cw, ch, cx, cy;
        }')"
        if ! magick "$tmp_full" -crop "$crop" +repage "$file" 2>"$err"; then
            local msg; msg="$(tr '\n' ' ' < "$err" | sed 's/ *$//')"
            rm -f "$err" "$tmp_full" "$file"
            fail "${msg:-magick crop failed}"
        fi
        rm -f "$tmp_full" "$err"
        return 0
    fi

    rm -f "$tmp_full"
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
        region_slurp_grim ;;
    *) echo "usage: screenshot.sh screen|region" >&2; exit 2 ;;
esac

command -v wl-copy >/dev/null || fail "wl-copy is not installed"
wl-copy --type image/png < "$file" || fail "wl-copy failed"
"$(dirname "$0")/thumbs.sh" "$file" >/dev/null
# "--": without it qs reads "show" as its own `ipc show` subcommand.
qs -c rei ipc call -- screenshot show "$file" >/dev/null 2>&1 || true
