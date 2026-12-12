#!/usr/bin/env bash
# keybind-set.sh FILE LINE KEYS
# Rebinds the keybind documented at 0-based LINE (`--| KEYS | ...`) in FILE (the rei keybinds.lua,
# left untouched): saves `["DEFAULT KEYS"] = "KEYS"` in ~/.config/rei/keybinds.lua, which
# keybinds.lua applies when Hyprland loads it, then reloads Hyprland. KEYS equal to the default
# removes the rebind. Exit 2 if KEYS is already bound elsewhere, 1 on bad input.
set -euo pipefail
file="$1" line="$2" keys="$3"
key_re='^([A-Z]+ \+ )*[A-Za-z0-9_]+$'
user="$HOME/.config/rei/keybinds.lua"

[[ "$line" =~ ^[0-9]+$ ]] || { echo "bad line" >&2; exit 1; }
[[ "$keys" =~ $key_re ]] || { echo "bad keys: $keys" >&2; exit 1; }
n=$((line + 1)) # sed is 1-based
comment="$(sed -n "${n}p" "$file")"
bind="$(sed -n "$((n + 1))p" "$file")"
[[ "$comment" == "--| "* ]] || { echo "line $line is not a keybind comment" >&2; exit 1; }
[[ "$bind" =~ ^hl\.bind\(\"([^\"]+)\" ]] || { echo "keybind at line $line is not a single hl.bind" >&2; exit 1; }
default="${BASH_REMATCH[1]}"

# Current rebinds: "DEFAULT<TAB>NEW" lines.
rebinds="$(sed -nE 's/^    \["([^"]+)"\] = "([^"]+)",$/\1\t\2/p' "$user" 2>/dev/null || true)"
effective() { # effective KEYS: what a default bind is bound to now
    local new; new="$(awk -F'\t' -v k="$1" '$1 == k { print $2 }' <<<"$rebinds")"
    echo "${new:-$1}"
}
norm() { tr '[:lower:]' '[:upper:]' <<<"$1" | tr -s ' '; }
target="$(norm "$keys")"
[ "$target" = "$(norm "$(effective "$default")")" ] && exit 0
while IFS= read -r used; do
    [ "$used" = "$default" ] && continue
    if [ "$(norm "$(effective "$used")")" = "$target" ]; then echo "already bound: $keys" >&2; exit 2; fi
done < <(grep -oE '^hl\.bind\("[^"]+"' "$file" | sed -E 's/^hl\.bind\("//; s/"$//')

mkdir -p "$(dirname "$user")"
{
    echo '-- Keybinds changed in rei Settings: ["DEFAULT KEYS"] = "NEW KEYS" (applied by hypr/keybinds.lua).'
    echo 'return {'
    awk -F'\t' -v k="$default" '$1 != k && $1 != "" { printf "    [\"%s\"] = \"%s\",\n", $1, $2 }' <<<"$rebinds"
    [ "$(norm "$keys")" != "$(norm "$default")" ] && printf '    ["%s"] = "%s",\n' "$default" "$keys"
    echo '}'
} > "$user.tmp"
mv "$user.tmp" "$user"
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null
exit 0
