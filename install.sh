#!/usr/bin/env bash
# Install rei: symlink the configs into ~/.config and prepare first boot.
#   ./install.sh             link configs (existing entries move to <name>.bak.<timestamp>)
#   ./install.sh --packages  also install the official packages from packages.txt (pacman)
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%s)"

case "${1:-}" in
    "") packages=false ;;
    --packages) packages=true ;;
    *) echo "usage: install.sh [--packages]" >&2; exit 1 ;;
esac

if $packages; then
    # Strip comments and blank lines; AUR packages are listed in a comment, install them yourself.
    sed -e 's/#.*//' -e '/^\s*$/d' "$REPO_DIR/packages.txt" | sudo pacman -S --needed -
fi

link() { # link <repo source> <target>
    local src="$1" dst="$2"
    [ -e "$src" ] || { echo "skip: $src (not in repo yet)"; return; }
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        echo "ok:   $dst"; return
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mv "$dst" "$dst.bak.$STAMP"
        echo "backup: $dst -> $dst.bak.$STAMP"
    fi
    ln -s "$src" "$dst"
    echo "link: $dst -> $src"
}

mkdir -p "$HOME/.config"
for dir in hypr kitty fish matugen wlogout; do
    link "$REPO_DIR/config/$dir" "$HOME/.config/$dir"
done

link "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"

# ~/.config/quickshell may itself be a symlink into another dotfiles repo: replace it with a real dir.
if [ -L "$HOME/.config/quickshell" ]; then
    mv "$HOME/.config/quickshell" "$HOME/.config/quickshell.bak.$STAMP"
    echo "backup: ~/.config/quickshell -> ~/.config/quickshell.bak.$STAMP"
fi
mkdir -p "$HOME/.config/quickshell"
link "$REPO_DIR/config/quickshell/rei" "$HOME/.config/quickshell/rei"

# First boot: scripts executable, expected dirs present, and a palette so nothing reads a missing file.
chmod +x "$REPO_DIR"/config/quickshell/rei/scripts/*.sh "$REPO_DIR"/config/matugen/wallpaper.sh "$REPO_DIR"/scripts/*.sh
mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/.cache/rei"
if [ ! -s "$HOME/.cache/rei/colors.json" ]; then
    if command -v matugen >/dev/null; then
        "$REPO_DIR/config/matugen/wallpaper.sh" --palette 2>/dev/null || echo "warn: matugen palette failed; built-in colors are used"
        echo "palette: generated fallback colors in ~/.cache/rei"
    else
        echo "warn: matugen not installed; run ./install.sh --packages"
    fi
fi

echo "rei installed. Put wallpapers in ~/Pictures/Wallpapers, then pick one in Settings (Super + I)."
