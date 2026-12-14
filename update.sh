#!/usr/bin/env bash
# Update rei for an existing install:
# pull the repo, re-verify config links (including per-user fish links),
# install any newly missing official packages from packages.txt (never -Syu),
# warn on missing AUR packages, and reload Hyprland / Quickshell.
#
#   ./update.sh [--yes] [--dry-run] [--no-restart]
#     --yes         install missing official packages without prompting
#     --dry-run     preview pull, links, and missing packages with zero side effects
#     --no-restart  do not restart the running Quickshell instance
#     --help        show this help
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

dry=false
yes=false
no_restart=false

for arg in "$@"; do
    case "$arg" in
        --dry-run) dry=true ;;
        --yes|-y) yes=true ;;
        --no-restart) no_restart=true ;;
        -h|--help)
            sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            printf 'update.sh: unknown option: %s (see --help)\n' "$arg" >&2
            exit 2
            ;;
    esac
done

list_pkgs() {
    sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$1"
}

missing_from() {
    comm -23 <(list_pkgs "$1" | sort -u) <(pacman -Qq 2>/dev/null | sort -u)
}

drain_stdin() {
    while IFS= read -rsn1 -t 0.01 _ 2>/dev/null; do :; done
    if [ -t 1 ]; then
        printf '\033[?25h'
    fi
}

pacman_preflight() {
    if [ -e /var/lib/pacman/db.lck ]; then
        if ! pgrep -x pacman >/dev/null 2>&1; then
            printf '[WARN] stale pacman lock found; removing /var/lib/pacman/db.lck\n'
            sudo rm -f /var/lib/pacman/db.lck
            sudo rm -rf /var/cache/pacman/pkg/download-*
        else
            printf '[FAIL] another pacman process is currently running\n' >&2
            exit 1
        fi
    fi
}

official_missing="$(missing_from "$REPO_DIR/packages.txt")"
aur_missing="$(missing_from "$REPO_DIR/packages-aur.txt")"
official_list="$(tr '\n' ' ' <<<"$official_missing")"
official_list="${official_list% }"
aur_list="$(tr '\n' ' ' <<<"$aur_missing")"
aur_list="${aur_list% }"

if $dry; then
    printf 'Dry run: nothing will be changed.\n'
    printf 'Would run: git pull --ff-only\n'
    printf 'Would re-verify config links via: ./install.sh --links-only --dry-run --yes\n'
    if [ -n "$official_missing" ]; then
        printf 'Missing official packages (packages.txt): %s\n' "$official_list"
        printf 'Would run: sudo pacman -S --needed %s\n' "$official_list"
    else
        printf 'All official packages in packages.txt are installed.\n'
    fi
    if [ -n "$aur_missing" ]; then
        printf '[WARN] Missing AUR packages (packages-aur.txt): %s\n' "$aur_list"
    fi
    exit 0
fi

printf '[1/4] Pulling latest changes...\n'
before="$(git rev-parse HEAD)"
git pull --ff-only
after="$(git rev-parse HEAD)"
if [ "$after" = "$before" ]; then
    printf 'rei is up to date (%s).\n' "$(git rev-parse --short HEAD)"
else
    git log --oneline "$before..HEAD"
fi

printf '\n[2/4] Verifying config links and theme cache...\n'
./install.sh --links-only --yes </dev/null

printf '\n[3/4] Checking packages...\n'
# Recompute after pull in case packages.txt or packages-aur.txt changed.
official_missing="$(missing_from "$REPO_DIR/packages.txt")"
aur_missing="$(missing_from "$REPO_DIR/packages-aur.txt")"
official_list="$(tr '\n' ' ' <<<"$official_missing")"
official_list="${official_list% }"
aur_list="$(tr '\n' ' ' <<<"$aur_missing")"
aur_list="${aur_list% }"

if [ -n "$official_missing" ]; then
    mapfile -t official_arr <<<"$official_missing"
    printf 'Missing official packages (%d): %s\n' "${#official_arr[@]}" "$official_list"
    install_it=false
    if $yes; then
        install_it=true
    elif [ -t 0 ]; then
        drain_stdin
        if read -r -p "Install missing official packages ($official_list)? [y/N] " reply </dev/tty 2>/dev/null; then
            case "${reply,,}" in
                y|yes) install_it=true ;;
            esac
        fi
    else
        printf 'Non-interactive session: skipping package install.\n'
    fi

    if $install_it; then
        pacman_preflight
        drain_stdin
        sudo pacman -S --needed "${official_arr[@]}"
        printf 'Installed missing official packages.\n'
    else
        printf 'Run manually to install: sudo pacman -S --needed %s\n' "$official_list"
    fi
else
    printf 'All official packages in packages.txt are installed.\n'
fi

if [ -n "$aur_missing" ]; then
    printf '[WARN] Missing AUR packages (install with ./install.sh or your AUR helper): %s\n' "$aur_list"
else
    printf 'All AUR packages in packages-aur.txt are installed.\n'
fi

printf '\n[4/4] Reloading desktop...\n'
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null && printf 'Hyprland reloaded.\n'
    if ! $no_restart && pgrep -u "$USER" -f '^qs -c rei( -n)?$' >/dev/null 2>&1; then
        setsid -f "$REPO_DIR/config/quickshell/rei/scripts/shell.sh" --restart >/dev/null 2>&1
        printf 'Shell restarted.\n'
    fi
else
    printf 'Not in a Hyprland session; skipping reload.\n'
fi
printf 'Update complete.\n'
