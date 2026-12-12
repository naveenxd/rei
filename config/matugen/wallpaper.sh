#!/usr/bin/env bash
# Set wallpaper and retheme everything: wallpaper.sh /path/to/image
set -euo pipefail
img="$(realpath "$1")"
mkdir -p ~/.cache/rei
awww img "$img" --transition-type fade --transition-duration 1 || true
matugen image "$img" -m dark --source-color-index 0 -q
ln -sfn "$img" ~/.cache/rei/wallpaper
