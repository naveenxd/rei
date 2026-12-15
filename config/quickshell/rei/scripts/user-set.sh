#!/usr/bin/env bash
# user-set.sh FILE KEY VALUE
# Saves a Settings change for this user in ~/.config/rei/ (end-4's custom/ idea): the repo keeps
# the defaults, so updating rei never touches these. Other lines of FILE are kept.
#   settings.lua   KEY = Hyprland option path ("general.gaps_in"), or monitor.NAME (VALUE = its
#                  scale), applied by hypr/hyprland.lua
#   hypridle.conf  KEY = $variable ("$lock_timeout"), sourced by hypr/hypridle.conf
# VALUE: number, true/false, or a plain string. VALUE "-" removes the override (back to default).
set -euo pipefail
file="${1:-}" key="${2:-}" value="${3:-}"
dir="$HOME/.config/rei"

if [[ "$value" =~ ^(true|false|-?[0-9]+(\.[0-9]+)?)$ ]]; then repl="$value"
elif [ "$value" = "-" ]; then repl=""
elif [[ "$value" =~ ^[A-Za-z0-9\ ._+/,@-]+$ ]]; then repl="\"$value\"" # "," for kb_layout, "@" for monitor mode
else echo "user-set: bad value: $value" >&2; exit 1; fi

case "$file" in
settings.lua)
    [[ "$key" =~ ^([a-z_]+(\.[a-z_0-9]+)+|monitor\.[A-Za-z0-9-]+(\.(scale|mode|position))?)$ ]] || { echo "user-set: bad option: $key" >&2; exit 1; }
    head='-- Hyprland options set in rei Settings (applied after the defaults by hypr/hyprland.lua).
return {'
    line="    [\"$key\"] = $repl,"
    match="    [\"$key\"] = "
    tail='}' ;;
hypridle.conf)
    [[ "$key" =~ ^\$[a-z_]+$ ]] || { echo "user-set: bad variable: $key" >&2; exit 1; }
    head='# Idle timeouts set in rei Settings (sourced by hypr/hypridle.conf).'
    line="$key = $value"
    match="$key = "
    tail='' ;;
*) echo "user-set: bad file: $file" >&2; exit 1 ;;
esac

mkdir -p "$dir"
f="$dir/$file"
# Existing entries except this key (entry lines only; the header and braces are rewritten).
others="$(grep -E '^(    \["|\$)' "$f" 2>/dev/null | grep -vF "$match" || true)"
{
    printf '%s\n' "$head"
    [ -n "$others" ] && printf '%s\n' "$others"
    [ -n "$repl" ] && printf '%s\n' "$line"
    [ -n "$tail" ] && printf '%s\n' "$tail"
} > "$f.tmp"
mv "$f.tmp" "$f"
