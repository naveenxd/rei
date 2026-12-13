#!/usr/bin/env bash
# launch.sh [--terminal] [--cwd DIR] -- COMMAND [ARGS...]
# Starts an app for the launcher. Outside the shell's own environment (QT_QUICK_BACKEND=software is
# for the shell only: Qt apps would render in software), in its own session so it outlives a shell
# restart, and with --terminal inside the user's terminal (apps.lua, as Settings › Apps sets it).
term=0 cwd=""
while [ $# -gt 0 ]; do
    case "$1" in
        --terminal) term=1 ;;
        --cwd) cwd="$2"; shift ;;
        --) shift; break ;;
        *) break ;;
    esac
    shift
done
[ $# -gt 0 ] || { echo "usage: launch.sh [--terminal] [--cwd DIR] -- COMMAND [ARGS...]" >&2; exit 1; }

unset QT_QUICK_BACKEND QS_ICON_THEME
# shell.sh drops the Qt platform theme for the shell itself; apps get the session's back.
[ -n "${REI_QPA_THEME:-}" ] && export QT_QPA_PLATFORMTHEME="$REI_QPA_THEME"
unset REI_QPA_THEME
[ -n "$cwd" ] && cd "$cwd" 2>/dev/null || cd "$HOME"

if [ "$term" = 1 ]; then
    t="$(sed -n 's/^ *terminal = "\(.*\)",$/\1/p' "$HOME/.config/rei/apps.lua" 2>/dev/null)"
    # shellcheck disable=SC2206 # the terminal setting may carry arguments
    t=(${t:-kitty})
    set -- "${t[@]}" -e "$@"
fi
exec setsid -f "$@" >/dev/null 2>&1 </dev/null
