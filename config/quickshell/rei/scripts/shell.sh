#!/usr/bin/env bash
# Start the rei shell (autostart). Its icon theme comes from look.sh (~/.cache/rei/shell-icons,
# matching the light/dark mode); qt6ct is for apps, so the shell does not load it.
#   shell.sh [--restart]
[ "${1:-}" = --restart ] && { qs -c rei kill >/dev/null 2>&1; sleep 0.3; }
# REI_QPA_THEME keeps the session's value so scripts/launch.sh can give it back to apps.
QS_ICON_THEME="$(cat "$HOME/.cache/rei/shell-icons" 2>/dev/null || echo Papirus-Dark)" \
REI_QPA_THEME="${QT_QPA_PLATFORMTHEME-}" \
    exec env -u QT_QPA_PLATFORMTHEME qs -c rei -n
