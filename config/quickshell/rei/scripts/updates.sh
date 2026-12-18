#!/usr/bin/env bash
# updates.sh check   "key<TAB>count<TAB>items" lines (items split by \x1f), each printed as its check
#                    finishes (Settings > Home). count -1 = could not check. Changes nothing.
# updates.sh rei     only the rei rows: "rei" (new commits upstream, after a git fetch) and "reihead"
#                    (one item: "<short hash> <subject>" of the current commit). For the Updates page.
# updates.sh run rei|system|failed|pacnew|orphans   the update or fix, interactive, in the user's terminal.
# updates.sh apply system|aur|flatpak|rei...   the chosen updates without a terminal, for the Updates
#                    page: plain output lines plus "@@step KEY" before and "@@done KEY STATUS" after each.
#                    Root goes through pkexec (the session's polkit agent asks); nothing is stored.
repo="$(readlink -f "$(dirname "$(readlink -f "$0")")/../../../..")" # config/quickshell/rei/scripts
# Another account using a shared clone cannot update it: its owner does.
[ -d "$repo/.git" ] && [ -O "$repo" ] || repo=""
helper="$(command -v yay || command -v paru)"
export GIT_TERMINAL_PROMPT=0
row() { printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}"; }
count() { grep -c . <<<"$1"; } # non-empty lines
list() { row "$1" "$(count "$2")" "$(grep . <<<"$2" | head -n 2000 | tr '\t' ' ' | paste -sd$'\x1f')"; }

check_rei() {
    local out
    [ -n "$repo" ] || return 0
    row reihead 1 "$(git -C "$repo" log -1 --format='%h %s' 2>/dev/null | tr '\t' ' ')"
    if timeout 30 git -C "$repo" fetch --quiet 2>/dev/null && out="$(git -C "$repo" log --format=%s 'HEAD..@{u}' 2>/dev/null)"; then list rei "$out"; else row rei -1; fi
}

check() {
    local out rc n err failed
    if command -v pacman >/dev/null; then row distro 1 arch; else row distro 0 non-arch; fi
    if command -v checkupdates >/dev/null; then row hascheckupdates 1 1; else row hascheckupdates 0 0; fi
    if [ -n "$helper" ]; then row hasaur 1 "${helper##*/}"; else row hasaur 0 ""; fi
    if command -v flatpak >/dev/null && [ -n "$(flatpak list 2>/dev/null)" ]; then row hasflatpak 1 1; else row hasflatpak 0 0; fi

    check_rei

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
    if command -v flatpak >/dev/null && [ -n "$(flatpak list 2>/dev/null)" ]; then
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
        rei) cmd='"$REPO/update.sh"' ;;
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

# Progress bars redraw with \r: strip ANSI escapes and normalize \r so the log stays clean.
lines() { stdbuf -oL -eL tr '\r' '\n' | stdbuf -oL -eL sed -u -r 's/\x1B\[[0-9;?]*[A-Za-z]//g'; }
# Give pacman/helpers a PTY so stdout is line-buffered instead of 4KB block-buffered.
pty_run() {
    if command -v script >/dev/null; then
        local cmd; printf -v cmd '%q ' "$@"
        script -qefc "$cmd" /dev/null 2>&1 | lines
        return "${PIPESTATUS[0]}"
    fi
    "$@" 2>&1 | lines
    return "${PIPESTATUS[0]}"
}
apply() {
    local key rc=0 one
    export LANG=C
    if [ -e /var/lib/pacman/db.lck ] && printf '%s\n' "$@" | grep -qxE 'system|aur'; then
        echo "Another package manager is running (/var/lib/pacman/db.lck). Try again when it finishes."
        exit 2
    fi
    # Official packages first: the AUR builds against them.
    for key in system aur flatpak rei; do
        printf '%s\n' "$@" | grep -qx "$key" || continue
        echo "@@step $key"
        case $key in
            system)
                if [ -n "${REI_IGNORE_SYSTEM:-}" ]; then
                    pty_run pkexec pacman -Syu --ignore "$REI_IGNORE_SYSTEM" --noconfirm --noprogressbar --color never; one=$?
                else
                    pty_run pkexec pacman -Syu --noconfirm --noprogressbar --color never; one=$?
                fi ;;
            aur)
                local -a aur_ign=()
                [ -n "${REI_IGNORE_AUR:-}" ] && aur_ign=(--ignore "$REI_IGNORE_AUR")
                if [ "${failed_system:-0}" = 1 ]; then echo "Skipped: the official packages did not update, and AUR packages build against them."; one=1
                elif [ -z "$helper" ]; then echo "No AUR helper (yay or paru) found."; one=1
                elif [ "${helper##*/}" = paru ]; then pty_run "$helper" -Sua "${aur_ign[@]}" --noconfirm --skipreview --sudo pkexec; one=$?
                else pty_run "$helper" -Sua "${aur_ign[@]}" --noconfirm --answerclean None --answerdiff None --sudo pkexec; one=$?; fi ;;
            flatpak)
                if [ -n "${REI_FLATPAK_APPS:-}" ]; then
                    # shellcheck disable=SC2086
                    flatpak update -y --noninteractive $REI_FLATPAK_APPS 2>&1 | lines; one=${PIPESTATUS[0]}
                else
                    flatpak update -y --noninteractive 2>&1 | lines; one=${PIPESTATUS[0]}
                fi ;;
            rei)
                if [ -z "$repo" ]; then echo "This copy of rei is not yours to update."; one=1
                else
                    # The shell reloads changed QML by itself: no restart from under this page.
                    "$repo/update.sh" --no-restart </dev/null 2>&1 | lines; one=${PIPESTATUS[0]}
                fi ;;
        esac
        printf "\n@@done %s %s\n" "$key" "$one" # the page drops the empty line
        [ "$key" = system ] && [ "$one" != 0 ] && failed_system=1
        [ "$one" = 0 ] || rc=1
    done
    exit $rc
}

case "${1:-}" in
    check) check ;;
    rei) check_rei ;;
    apply) shift; apply "$@" ;;
    apply-bg)
        shift
        cache="$HOME/.cache/rei"
        mkdir -p "$cache"
        : > "$cache/update.log"
        printf 'running:%s\n' "$$" > "$cache/update.state"
        setsid -f bash -c '
            "$1" apply "${@:2}" > "$HOME/.cache/rei/update.log" 2>&1
            rc=$?
            printf "done:%s\n" "$rc" > "$HOME/.cache/rei/update.state"
        ' _ "$0" "$@" </dev/null >/dev/null 2>&1 ;;
    run) run "${2:-}" ;;
    *) echo "usage: updates.sh check | rei | apply system|aur|flatpak|rei... | run rei|system|failed|pacnew|orphans" >&2; exit 1 ;;
esac
