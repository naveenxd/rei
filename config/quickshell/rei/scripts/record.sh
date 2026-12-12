#!/usr/bin/env bash
# record.sh region|full|stop|toggle-region|toggle-full
# Screen recording with wf-recorder into ~/Videos/Recordings. Tells the shell when it starts and
# stops (qs ipc), so the bar shows a red pill without polling.
set -u
dir="$HOME/Videos/Recordings"
notify() { qs -c rei ipc call recorder "$1" >/dev/null 2>&1 || true; }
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
        args=(-o "$(hyprctl activeworkspace -j | jq -r .monitor)")
    fi
    notify started
    wf-recorder "${args[@]}" -f "$out" >/dev/null 2>&1
    notify stopped
    notify-send -a Recorder "Recording saved" "$out"
}

case "${1:-}" in
    region|full) running || start "$1" ;;
    stop) stop ;;
    toggle-region) if running; then stop; else start region; fi ;;
    toggle-full) if running; then stop; else start full; fi ;;
    *) echo "usage: record.sh region|full|stop|toggle-region|toggle-full" >&2; exit 1 ;;
esac
