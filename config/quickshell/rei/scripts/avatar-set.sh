#!/usr/bin/env bash
# avatar-set.sh [IMAGE]   Sets this user's profile picture. Without IMAGE, asks with a file dialog
# (zenity or kdialog). Writes ~/.config/rei/avatar.png (512 px square, lock screen), ~/.face
# (other apps) and ~/.cache/rei/avatar.png (256 px circle, shell). Prints "ok" when done.
set -euo pipefail
img="${1:-}"
if [ -z "$img" ]; then
    pics="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME")/"
    if command -v zenity >/dev/null; then
        img="$(zenity --file-selection --title="Profile picture" --filename="$pics" \
            --file-filter='Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif' 2>/dev/null)" || exit 0
    elif command -v kdialog >/dev/null; then
        img="$(kdialog --title "Profile picture" --getopenfilename "$pics" 'image/png image/jpeg image/webp image/bmp image/gif' 2>/dev/null)" || exit 0
    else
        echo "avatar-set: install zenity to pick a picture" >&2; exit 1
    fi
fi
[ -f "$img" ] || { echo "avatar-set: no such file: $img" >&2; exit 1; }

umask 077 # private copies; ~/.face is opened up below for the login screen
mkdir -p "$HOME/.config/rei" "$HOME/.cache/rei"
sq="$HOME/.config/rei/avatar.png"
magick "$img[0]" -auto-orient -resize '512x512^' -gravity center -extent 512x512 "$sq.tmp.png"
mv "$sq.tmp.png" "$sq"
cp "$sq" "$HOME/.face"
chmod 644 "$HOME/.face" # display managers read it as another user
magick "$sq" -resize 256x256 -alpha set \( -size 256x256 xc:black -fill white -draw 'circle 127.5,127.5 127.5,0' \) \
    -alpha off -compose CopyOpacity -composite "PNG32:$HOME/.cache/rei/avatar.png"
echo ok
