#!/usr/bin/env bash
# Switch this account from end-4 (illogical-impulse) to rei, or back.
#   scripts/migrate-from-end4.sh            back up, stop end-4's shell, install rei
#   scripts/migrate-from-end4.sh --restore  put the end-4 configs back from the latest backup
# Backups: ~/.local/share/rei-migration/<timestamp>/ (copies of every ~/.config entry rei
# replaces, plus ~/.local/state/quickshell). Symlinks are kept as symlinks.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_ROOT="$HOME/.local/share/rei-migration"
ENTRIES=(hypr kitty fish matugen wlogout quickshell starship.toml)

confirm() {
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]]
}

restore() {
    local latest
    latest="$(ls -1d "$BACKUP_ROOT"/*/ 2>/dev/null | sort | tail -n1)"
    [ -n "$latest" ] || { echo "No backup in $BACKUP_ROOT" >&2; exit 1; }
    echo "Restore end-4 configs from $latest"
    confirm "This replaces the rei links in ~/.config. Continue?" || exit 1

    local stamp; stamp="$(date +%s)"
    for e in "${ENTRIES[@]}"; do
        dst="$HOME/.config/$e"
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            # Keep whatever is there (rei links or edits) instead of deleting it.
            mv "$dst" "$dst.rei.$stamp"
        fi
        if [ -e "$latest/config/$e" ] || [ -L "$latest/config/$e" ]; then
            cp -a "$latest/config/$e" "$dst"
            echo "restored: $dst"
        else
            echo "removed:  $dst (not there before rei; kept as $dst.rei.$stamp)"
        fi
    done
    if [ -d "$latest/state-quickshell" ]; then
        rm -rf "$HOME/.local/state/quickshell"
        cp -a "$latest/state-quickshell" "$HOME/.local/state/quickshell"
        echo "restored: ~/.local/state/quickshell"
    fi

    pkill -u "$USER" -x qs || true
    echo "Done. Log out and back in to start end-4 again."
}

migrate() {
    local dir="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)"
    echo "This will:"
    echo "  1. copy ~/.config/{${ENTRIES[*]}} and ~/.local/state/quickshell to $dir"
    echo "  2. stop end-4's shell (quickshell) for $USER"
    echo "  3. run install.sh (links rei into ~/.config)"
    echo "  4. generate the initial theme palette"
    confirm "Continue?" || exit 1

    mkdir -p "$dir/config"
    for e in "${ENTRIES[@]}"; do
        src="$HOME/.config/$e"
        if [ -e "$src" ] || [ -L "$src" ]; then
            cp -a "$src" "$dir/config/$e"
            echo "backup: $src"
        fi
    done
    if [ -d "$HOME/.local/state/quickshell" ]; then
        cp -a "$HOME/.local/state/quickshell" "$dir/state-quickshell"
        echo "backup: ~/.local/state/quickshell"
    fi

    # end-4 runs as `quickshell`, rei as `qs`, so this only stops end-4.
    pkill -u "$USER" -x quickshell || true

    "$REPO_DIR/install.sh"

    # Theme from the current wallpaper if one is known, else the fallback palette.
    if [ -s "$HOME/.cache/rei/current_wallpaper" ]; then
        "$HOME/.config/matugen/wallpaper.sh" "$(cat "$HOME/.cache/rei/current_wallpaper")" || true
    else
        "$HOME/.config/matugen/wallpaper.sh" --palette || true
    fi

    echo
    echo "rei is installed. Log out and back in to start it (autostart.lua runs at login)."
    echo "To go back: $0 --restore"
}

case "${1:-}" in
    "") migrate ;;
    --restore) restore ;;
    *) echo "usage: migrate-from-end4.sh [--restore]" >&2; exit 1 ;;
esac
