#!/usr/bin/env bash
# Update rei for an existing install: pull the repo, re-check the config links and the theme cache,
# report packages added since, and reload Hyprland and the shell. No system setup (see install.sh).
#   ./update.sh               (--no-restart: leave the running shell alone; it reloads changed QML)
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"
list() { sed -e 's/#.*//' -e '/^\s*$/d' "$1"; }

before="$(git rev-parse HEAD)"
git pull --ff-only
if [ "$(git rev-parse HEAD)" = "$before" ]; then echo "rei is up to date."
else git log --oneline "$before..HEAD"; fi

./install.sh --links-only --yes </dev/null

# New packages are not installed here: installing without a full upgrade is a partial upgrade.
# shellcheck disable=SC2046 # one package per word
missing="$(pacman -T $(list packages.txt) $(list packages-aur.txt) 2>/dev/null | tr '\n' ' ' || true)"
if [ -n "$missing" ]; then
    echo "Packages rei needs that are not installed: $missing"
    echo "Install them with a full upgrade: ./install.sh"
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null && echo "Hyprland reloaded."
    if [ "${1:-}" != --no-restart ] && pgrep -u "$USER" -f '^qs -c rei( -n)?$' >/dev/null; then
        setsid -f "$REPO_DIR/config/quickshell/rei/scripts/shell.sh" --restart >/dev/null 2>&1
        echo "Shell restarted."
    fi
fi
