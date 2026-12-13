#!/usr/bin/env bash
# record.sh region|full|stop|toggle-region|toggle-full
# Screen recording with wf-recorder into ~/Videos/Recordings. While it records,
# ~/.cache/rei/recording holds the start time (epoch seconds); otherwise it is empty. The shell
# watches that file (inotify), so the bar pill and its timer never miss a stop, even across reloads.
set -u
umask 077
dir="$HOME/Videos/Recordings"
state="$HOME/.cache/rei/recording"
mkdir -p "$(dirname "$state")"
running() { pgrep -u "$USER" -x wf-recorder >/dev/null; }

stop() {
    pkill -u "$USER" -INT -x wf-recorder
}

start() { # start region|full
    mkdir -p "$dir"
    local out="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4" args=()
    if [ "$1" = region ]; then
        local geo; geo="$(slurp)" || exit 0 # cancelled
        args=(-g "$geo")
    else
        local mon; mon="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor // empty' 2>/dev/null)"
        [ -n "$mon" ] && [ "$mon" != null ] || { notify-send -a Recorder "Recording failed" "No focused monitor found"; exit 1; }
        args=(-o "$mon")
    fi
    date +%s > "$state"
    trap ': > "$state"' EXIT
    wf-recorder "${args[@]}" -f "$out" >/dev/null 2>&1
    : > "$state"
    if [ -s "$out" ]; then notify-send -a Recorder "Recording saved" "$out"
    else rm -f "$out"; notify-send -a Recorder "Recording failed" "wf-recorder did not write $out"; fi
}

case "${1:-}" in
    region|full) running || start "$1" ;;
    stop) stop ;;
    toggle-region) if running; then stop; else start region; fi ;;
    toggle-full) if running; then stop; else start full; fi ;;
    *) echo "usage: record.sh region|full|stop|toggle-region|toggle-full" >&2; exit 1 ;;
esac
