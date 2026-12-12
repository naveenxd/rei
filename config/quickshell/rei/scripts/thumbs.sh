#!/usr/bin/env bash
# thumbs.sh DIR
# Creates missing 400x225 JPEG thumbnails in ~/.cache/rei/thumbs/<md5(path)>.jpg, then prints
# the image paths. The shell only decodes these small files, never the full-size wallpapers.
set -u
dir="$1"
out="$HOME/.cache/rei/thumbs"
mkdir -p "$out"

list="$(find -L "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort)"

thumb() {
    local t
    t="$2/$(printf %s "$1" | md5sum | cut -d' ' -f1).jpg"
    [ -s "$t" ] || magick -define jpeg:size=800x450 "$1[0]" -thumbnail 400x225^ -gravity center -extent 400x225 -quality 82 "$t" 2>/dev/null
}
export -f thumb
[ -n "$list" ] && printf '%s\0' "$list" | tr '\n' '\0' | xargs -0 -r -P4 -I{} bash -c 'thumb "$1" "$2"' _ {} "$out"
printf '%s\n' "$list"
