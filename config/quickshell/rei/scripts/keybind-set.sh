#!/usr/bin/env bash
# keybind-set.sh FILE LINE KEYS
# Rebinds the keybind documented at 0-based LINE (`--| KEYS | ...`) in FILE: rewrites that comment
# and the single `hl.bind("OLD", ...)` on the next line to KEYS, e.g. "SUPER + SHIFT + K".
# Exit 2 if KEYS is already bound elsewhere, 1 on bad input. Edits in place (keeps the owner).
set -euo pipefail
file="$1" line="$2" keys="$3"
key_re='^([A-Z]+ \+ )*[A-Za-z0-9_]+$'

[[ "$line" =~ ^[0-9]+$ ]] || { echo "bad line" >&2; exit 1; }
[[ "$keys" =~ $key_re ]] || { echo "bad keys: $keys" >&2; exit 1; }
n=$((line + 1)) # sed/awk are 1-based

comment="$(sed -n "${n}p" "$file")"
bind="$(sed -n "$((n + 1))p" "$file")"
[[ "$comment" == "--| "* ]] || { echo "line $line is not a keybind comment" >&2; exit 1; }
[[ "$bind" =~ ^hl\.bind\(\"([^\"]+)\" ]] || { echo "keybind at line $line is not a single hl.bind" >&2; exit 1; }
old="${BASH_REMATCH[1]}"
[ "$old" = "$keys" ] && exit 0

# Normalize for comparison: case-insensitive, single spaces.
norm() { tr '[:lower:]' '[:upper:]' <<<"$1" | tr -s ' '; }
target="$(norm "$keys")"
while IFS= read -r used; do
    if [ "$(norm "$used")" = "$target" ]; then echo "already bound: $keys" >&2; exit 2; fi
done < <(grep -oE '^hl\.bind\("[^"]+"' "$file" | sed -E 's/^hl\.bind\("//; s/"$//')

out="$(awk -v n="$n" -v keys="$keys" -v old="$old" '
    NR == n     { sub(/^--\| [^|]+ \|/, "--| " keys " |") }
    NR == n + 1 { i = index($0, "\"" old "\""); $0 = substr($0, 1, i) keys substr($0, i + length(old) + 1) }
    { print }' "$file")"
printf '%s\n' "$out" > "$file"
