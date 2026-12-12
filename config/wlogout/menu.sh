#!/usr/bin/env bash
# Toggle the session menu. Builds ~/.cache/rei/wlogout.css from the generated colors (or the
# fallback) plus style.css, and recolors icons/ to the theme (on_surface, on_primary on hover),
# so wlogout never starts unstyled and its icons always contrast.
set -u
pkill -u "$USER" -x wlogout && exit 0
dir="$(dirname "$(readlink -f "$0")")"
cache="$HOME/.cache/rei"
icons="$cache/wlogout-icons"
mkdir -p "$icons"
colors="$cache/wlogout-colors.css"
[ -s "$colors" ] || colors="$dir/fallback-colors.css"

color() { sed -n "s/^@define-color $1 \(#[0-9a-fA-F]\{6\}\);/\1/p" "$colors"; }
fg="$(color on_surface)" on="$(color on_primary)"
for svg in "$dir"/icons/*.svg; do
    name="$(basename "$svg" .svg)"
    sed "s/currentColor/${fg:-#cdd6f4}/" "$svg" > "$icons/$name.svg"
    sed "s/currentColor/${on:-#11111b}/" "$svg" > "$icons/$name-on.svg"
done

{ cat "$colors"; sed "s#@ICONS@#$icons#g" "$dir/style.css"; } > "$cache/wlogout.css"
# Five 200 x 220 cards (184 px + 2 x 8 px margin, see style.css) centered on the focused monitor.
read -r w h < <(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused) | "\(.width / .scale | floor) \(.height / .scale | floor)"' 2>/dev/null)
x=$(( (${w:-1920} - 5 * 200) / 2 )) y=$(( ${h:-1080} / 2 - 110 ))
exec wlogout -C "$cache/wlogout.css" -l "$dir/layout" -p layer-shell -b 5 -c 0 -r 0 -T "$y" -B "$y" -L "$x" -R "$x"
