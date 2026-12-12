#!/usr/bin/env bash
# apps-set.sh ROLE COMMAND [DESKTOP_ID]
# Sets a default app for this user: writes ROLE = "COMMAND" into ~/.config/rei/apps.lua (read by
# hypr/keybinds.lua), makes the app the system default where there is one (xdg-mime /
# xdg-settings / xdg-terminal-exec), and reloads Hyprland.
#   ROLE: terminal fileManager tuiFileManager browser codeEditor textEditor volumeMixer taskManager
set -euo pipefail
role="${1:-}" cmd="${2:-}" id="${3:-}"
case "$role" in
    terminal|fileManager|tuiFileManager|browser|codeEditor|textEditor|volumeMixer|taskManager) ;;
    *) echo "apps-set: bad role: $role" >&2; exit 1 ;;
esac
[[ "$cmd" =~ ^[A-Za-z0-9\ ._+/-]+$ ]] || { echo "apps-set: bad command: $cmd" >&2; exit 1; }
[[ -z "$id" || "$id" =~ ^[A-Za-z0-9._+-]+\.desktop$ ]] || { echo "apps-set: bad desktop id: $id" >&2; exit 1; }

file="$HOME/.config/rei/apps.lua"
mkdir -p "$(dirname "$file")"
# Keep the other roles, replace this one.
others="$(grep -E '^    [A-Za-z]+ = "' "$file" 2>/dev/null | grep -v "^    $role = " || true)"
{
    echo '-- Written by rei Settings › Apps & Terminal. Overrides the defaults in hypr/keybinds.lua.'
    echo 'return {'
    [ -n "$others" ] && printf '%s\n' "$others"
    printf '    %s = "%s",\n' "$role" "$cmd"
    echo '}'
} > "$file.tmp"
mv "$file.tmp" "$file"

if [ -n "$id" ]; then
    case "$role" in
        browser)
            xdg-settings set default-web-browser "$id" 2>/dev/null || true
            xdg-mime default "$id" x-scheme-handler/http x-scheme-handler/https text/html ;;
        fileManager) xdg-mime default "$id" inode/directory ;;
        textEditor) xdg-mime default "$id" text/plain ;;
        terminal) printf '%s\n' "$id" > "$HOME/.config/xdg-terminals.list" ;; # xdg-terminal-exec
    esac
fi
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null
exit 0
