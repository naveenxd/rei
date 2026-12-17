#!/usr/bin/env bash
# Start the rei shell (autostart). Its icon theme comes from look.sh (~/.cache/rei/shell-icons,
# matching the light/dark mode); qt6ct is for apps, so the shell does not load it.
#   shell.sh [--restart]
# rei's per-user files (clipboard previews, screen time, avatar, settings) stay private on a shared
# machine: the folders are 0700, so other accounts cannot open anything inside.
mkdir -p "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
chmod 700 "$HOME/.cache/rei" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
if [ "${1:-}" = --restart ]; then
    qs -c rei kill >/dev/null 2>&1 || true
    sleep 0.3
    (
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
            sleep 0.3
            qs -c rei ipc call -- osd toast "Reloaded" >/dev/null 2>&1 && exit 0
        done
    ) &
fi
# REI_QPA_THEME keeps the session's value so scripts/launch.sh can give it back to apps.
if [ "${1:-}" = --restart ] || [ -t 1 ]; then
    QS_NO_RELOAD_POPUP=1 \
    QS_ICON_THEME="$(cat "$HOME/.cache/rei/shell-icons" 2>/dev/null || echo Papirus-Dark)" \
    REI_QPA_THEME="${QT_QPA_PLATFORMTHEME-}" \
        setsid -f env -u QT_QPA_PLATFORMTHEME qs -c rei -n >/dev/null 2>&1
    exit 0
fi
QS_NO_RELOAD_POPUP=1 \
QS_ICON_THEME="$(cat "$HOME/.cache/rei/shell-icons" 2>/dev/null || echo Papirus-Dark)" \
REI_QPA_THEME="${QT_QPA_PLATFORMTHEME-}" \
    exec env -u QT_QPA_PLATFORMTHEME qs -c rei -n
