#!/usr/bin/env bash
# Update rei for an existing install: pull the repo, re-check the config links and the theme cache,
# install official packages that packages.txt now needs but this machine lacks, and reload Hyprland
# and the shell. No system setup (see install.sh) and no full system upgrade here.
#   ./update.sh [--yes] [--dry-run] [--no-restart]
#     (no flag: ask before installing missing packages from packages.txt)
#     --yes      install the missing official packages without asking
#     --dry-run  show the pull, the links and the missing packages; change nothing
#     --no-restart  leave the running shell alone; it reloads changed QML
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"
list() { sed -e 's/#.*//' -e '/^\s*$/d' "$1"; }

dry=false yes=false no_restart=false
for arg in "$@"; do
    case "$arg" in
        --dry-run) dry=true ;;
        --yes) yes=true ;;
        --no-restart) no_restart=true ;;
        *) echo "update.sh: unknown option $arg" >&2; exit 2 ;;
    esac
done

# Names in $1 that `pacman -Qq` does not list, one per line.
missing_from() {
    comm -23 <(list "$1" | sort -u) <(pacman -Qq 2>/dev/null | sort -u)
}

official_missing="$(missing_from packages.txt)"
aur_missing="$(missing_from packages-aur.txt)"
official_list="$(tr '\n' ' ' <<<"$official_missing")"
official_list="${official_list% }"
aur_list="$(tr '\n' ' ' <<<"$aur_missing")"
aur_list="${aur_list% }"

if $dry; then
    echo "Dry run: nothing is changed."
    echo "Would pull the repo and re-check the config links."
    if [ -n "$official_missing" ]; then
        echo "Missing packages from packages.txt: $official_list"
        echo "Would run: sudo pacman -S --needed $official_list"
    else
        echo "All packages in packages.txt are installed."
    fi
    if [ -n "$aur_missing" ]; then
        echo "Missing AUR packages (install with ./install.sh): $aur_list"
    fi
    exit 0
fi

before="$(git rev-parse HEAD)"
git pull --ff-only
if [ "$(git rev-parse HEAD)" = "$before" ]; then echo "rei is up to date."
else git log --oneline "$before..HEAD"; fi

./install.sh --links-only --yes </dev/null

# Recompute after the pull: packages.txt may have gained names.
official_missing="$(missing_from packages.txt)"
aur_missing="$(missing_from packages-aur.txt)"
official_list="$(tr '\n' ' ' <<<"$official_missing")"
official_list="${official_list% }"
aur_list="$(tr '\n' ' ' <<<"$aur_missing")"
aur_list="${aur_list% }"

if [ -n "$official_missing" ]; then
    mapfile -t official_arr <<<"$official_missing"
    install_it=false
    if $yes; then
        install_it=true
    elif read -r -p "Install missing packages ($official_list)? [y/N] " reply </dev/tty 2>/dev/null; then
        case "${reply,,}" in y|yes) install_it=true ;; esac
    else
        echo "No terminal to ask in; skipped."
    fi
    if $install_it; then
        sudo pacman -S --needed "${official_arr[@]}"
    else
        echo "Skipped. Install them later with: sudo pacman -S --needed $official_list"
    fi
fi
if [ -n "$aur_missing" ]; then
    echo "Missing AUR packages (install with ./install.sh): $aur_list"
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null && echo "Hyprland reloaded."
    if ! $no_restart && pgrep -u "$USER" -f '^qs -c rei( -n)?$' >/dev/null; then
        setsid -f "$REPO_DIR/config/quickshell/rei/scripts/shell.sh" --restart >/dev/null 2>&1
        echo "Shell restarted."
    fi
fi
