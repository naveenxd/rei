#!/usr/bin/env bash
# thumbs.sh DIR|FILE
# Prints the readable image paths at once, then a "-- N" line (N images it may not read, e.g. another
# account's), then creates the missing 400x225 JPEG thumbnails
# in ~/.cache/rei/thumbs/<md5(path)>.jpg, printing each path as its thumbnail is written. The shell
# only decodes these small files, never the full-size wallpapers.
set -u
dir="$1"
out="$HOME/.cache/rei/thumbs"
mkdir -p "$out"

[ -d "$dir" ] && find "$out" -maxdepth 1 -type f -name '*.jpg' -atime +30 -mtime +30 -delete 2>/dev/null || true

images=(-type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \))
list="$(find -L "$dir" "${images[@]}" -readable | sort)"
[ -n "$list" ] && printf '%s\n' "$list"
echo "-- $(find -L "$dir" "${images[@]}" ! -readable | wc -l)"

thumb() {
    local t
    t="$2/$(printf %s "$1" | md5sum | cut -d' ' -f1).jpg"
    [ -s "$t" ] && return
    # Written aside, then renamed: closing the picker mid-way must not leave half a thumbnail behind.
    magick -define jpeg:size=800x450 "$1[0]" -thumbnail 400x225^ -gravity center -extent 400x225 -quality 82 "jpg:$t.$$" 2>/dev/null \
        && mv -f "$t.$$" "$t" && printf '%s\n' "$1" || rm -f "$t.$$"
}
export -f thumb
[ -n "$list" ] && printf '%s\n' "$list" | tr '\n' '\0' | xargs -0 -r -P2 -I{} nice -n 10 bash -c 'thumb "$1" "$2"' _ {} "$out"
