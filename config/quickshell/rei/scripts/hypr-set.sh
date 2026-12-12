#!/usr/bin/env bash
# hypr-set.sh FILE KEY VALUE
# Sets the first `KEY = <value>` line in FILE (a rei Hyprland Lua or hyprlang file).
# Edits in place, so the file keeps its owner. VALUE: number, true/false, or a plain
# string (written quoted, for `local terminal = "kitty"` style lines).
set -euo pipefail
file="$1" key="$2" value="$3"

[[ "$key" =~ ^\$?[A-Za-z_][A-Za-z_\ ]*$ ]] || { echo "hypr-set: bad key: $key" >&2; exit 1; }
if [[ "$value" =~ ^(true|false|-?[0-9]+(\.[0-9]+)?)$ ]]; then
    repl="$value"
elif [[ "$value" =~ ^[A-Za-z0-9\ ._+/-]+$ ]]; then
    repl="\"$value\""
else
    echo "hypr-set: bad value: $value" >&2; exit 1
fi

k="${key//\$/\\\$}"
out="$(sed -E "0,/^(\s*$k = )[^,]+/s##\1$repl#" "$file")"
printf '%s\n' "$out" > "$file"
