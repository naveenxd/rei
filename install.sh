#!/usr/bin/env bash
# Symlink rei configs into ~/.config. Existing entries are moved to <name>.bak.<timestamp>.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%s)"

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

echo "rei installed."
