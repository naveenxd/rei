#!/usr/bin/env bash
# updates.sh check   "key<TAB>count<TAB>items" lines (items split by \x1f), each printed as its check
#                    finishes (Settings > Home). count -1 = could not check. Changes nothing.
# updates.sh run rei|system|failed|pacnew|orphans   the update or fix, interactive, in the user's terminal.
repo="$(readlink -f "$(dirname "$(readlink -f "$0")")/../../../..")" # config/quickshell/rei/scripts
# Another account using a shared clone cannot update it: its owner does.
[ -d "$repo/.git" ] && [ -O "$repo" ] || repo=""
helper="$(command -v yay || command -v paru)"
export GIT_TERMINAL_PROMPT=0
row() { printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}"; }
count() { grep -c . <<<"$1"; } # non-empty lines
list() { row "$1" "$(count "$2")" "$(grep . <<<"$2" | head -n 200 | tr '\t' ' ' | paste -sd$'\x1f')"; }

check() {
    local out rc n err failed
    if [ -n "$repo" ]; then
        if timeout 30 git -C "$repo" fetch --quiet 2>/dev/null && out="$(git -C "$repo" log --format=%s 'HEAD..@{u}' 2>/dev/null)"; then list rei "$out"; else row rei -1; fi
    fi

    if command -v checkupdates >/dev/null; then # own copy of the package db: no partial-upgrade risk
        out="$(timeout 90 checkupdates 2>/dev/null)"; rc=$?
        case $rc in 0) list system "$out" ;; 2) row system 0 ;; *) row system -1 ;; esac
    fi
    if [ -n "$helper" ]; then
        err="$(mktemp)"
        out="$(timeout 90 "$helper" -Qua 2>"$err")"; rc=$?
        out="$(grep -v '\[ignored\]' <<<"$out")"
        n="$(count "$out")"
        # Exit 1 also means "nothing to do", so only the messages tell a failure apart.
        if [ "$n" = 0 ] && { [ $rc = 124 ] || grep -qiE 'error|failed|could not|timeout|dial|lookup' "$err"; }; then n=-1; fi
        rm -f "$err"
        if [ "$n" = -1 ]; then row aur -1; else list aur "$out"; fi
    fi
    if command -v flatpak >/dev/null; then
        if out="$(timeout 60 flatpak remote-ls --updates --columns=application 2>/dev/null)"; then list flatpak "$out"
        else row flatpak -1; fi
    fi

    [ -d "/usr/lib/modules/$(uname -r)" ] || row reboot 1
    failed="$({ systemctl --failed --no-legend --plain; systemctl --user --failed --no-legend --plain; } 2>/dev/null | awk '{print $1}' | paste -sd' ')"
    list failed "$(tr ' ' '\n' <<<"$failed")"
    command -v pacman >/dev/null && list orphans "$(pacman -Qtdq 2>/dev/null)"
    command -v pacdiff >/dev/null && list pacnew "$(pacdiff -o 2>/dev/null)"
}

run() {
    local term cmd
    term="$(sed -n 's/^ *terminal = "\(.*\)",$/\1/p' "$HOME/.config/rei/apps.lua" 2>/dev/null)"
    case "$1" in
        rei) cmd='git -C "$REPO" pull --ff-only && "$REPO/install.sh" --links-only
            git -C "$REPO" diff --name-only ORIG_HEAD HEAD 2>/dev/null | grep -q "^packages" && echo "Packages changed: run $REPO/install.sh"' ;;
        system) if [ -n "$helper" ]; then cmd='"$HELPER" -Syu'; else cmd='sudo pacman -Syu'; fi
            command -v flatpak >/dev/null && cmd="$cmd; flatpak update" ;;
        failed) cmd='for s in --system --user; do for u in $(systemctl $s --failed --no-legend --plain | awk "{print \$1}"); do
            systemctl $s status --no-pager "$u"; echo; done; done' ;;
        pacnew) if command -v nvim >/dev/null; then cmd='sudo DIFFPROG="nvim -d" pacdiff'; else cmd='sudo DIFFPROG="diff -u" pacdiff'; fi ;;
        orphans) cmd='sudo pacman -Rns $(pacman -Qtdq)' ;; # pacman lists them and asks first
        *) echo "updates.sh: run rei|system|failed|pacnew|orphans" >&2; exit 1 ;;
    esac
    export REPO="$repo" HELPER="$helper"
    # shellcheck disable=SC2086 # the terminal setting may carry arguments
    exec setsid -f ${term:-kitty} -e bash -c "$cmd; echo; read -rp 'Press Enter to close '"
}

case "${1:-}" in
    check) check ;;
    run) run "${2:-}" ;;
    *) echo "usage: updates.sh check | run rei|system|failed|pacnew|orphans" >&2; exit 1 ;;
esac
