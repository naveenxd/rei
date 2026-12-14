#!/usr/bin/env bash
# Install rei on Arch Linux (or an Arch-based distro), from a bare TTY install to a ready desktop:
# packages (pacman + AUR), services, login screen, shell, config links, theme. Then reboot.
#
#   ./install.sh               everything: checks the system, shows a setup menu, then installs
#   ./install.sh --links-only  only link the configs into ~/.config and prepare the theme cache
#   ./install.sh --dry-run     show the menu and every step, change nothing
#   ./install.sh --yes         no menu or questions: the defaults (still asks for the sudo password)
#   ./install.sh --no-dm       do not set up a login screen (start Hyprland yourself: start-hyprland)
#
# Safe to run again: packages use --needed, links that already point here are kept, and anything
# replaced in ~/.config or /etc is moved to <name>.bak.<timestamp>. Build output goes to
# ~/.local/share/rei/install-<timestamp>.log. Existing users: ./update.sh is faster.
# shellcheck disable=SC2088 # "~/..." in messages is meant literally
set -Eeuo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%s)"
full=true dry=false yes=false dm=true
for arg in "$@"; do
    case "$arg" in
        --links-only) full=false ;;
        --dry-run) dry=true ;;
        --yes|-y) yes=true ;;
        --no-dm) dm=false ;;
        -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "install.sh: unknown option $arg (see --help)" >&2; exit 1 ;;
    esac
done

# --------------------------------------------------------------------------- output
bold=$'\e[1m' dim=$'\e[2m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[31m' blue=$'\e[34m' reset=$'\e[0m'
[ -t 1 ] || bold="" dim="" green="" yellow="" red="" blue="" reset=""
STEP_N=0 STEPS=2 CURRENT="setup"
$full && STEPS=6
step() { STEP_N=$((STEP_N + 1)); CURRENT="$*"; printf '\n%s[%d/%d] %s%s\n' "$bold$blue" "$STEP_N" "$STEPS" "$*" "$reset"; }
info() { printf '    %s\n' "$*"; }
ok() { printf '    %s[OK]%s   %s\n' "$green" "$reset" "$*"; }
skip() { printf '    %s[SKIP] %s%s\n' "$dim" "$*" "$reset"; }
warn() { printf '    %s[WARN]%s %s\n' "$yellow" "$reset" "$*"; }
die() { printf '%s[FAIL]%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }
# run CMD...: small, quick commands, shown with --dry-run.
run() { if $dry; then printf '    %s$ %s%s\n' "$dim" "$*" "$reset"; else "$@"; fi; }

LOG=/dev/null
if ! $dry; then
    mkdir -p "$HOME/.local/share/rei" && chmod 700 "$HOME/.local/share/rei"
    LOG="$HOME/.local/share/rei/install-$STAMP.log"
    : > "$LOG"
fi
# task LABEL CMD...: long command (packages, builds): output to the log, a spinner, then a badge.
# The spinner waits with `read -t` on a FIFO (bash builtin only). It does not run sleep, sed or tail
# while pacman runs: a -Syu mid-glibc-upgrade can take those binaries away.
task() {
    local label="$1"; shift
    if $dry; then printf '    %s[DRY]%s  %s  %s$ %s%s\n' "$blue" "$reset" "$label" "$dim" "$*" "$reset"; return 0; fi
    printf '\n==> %s\n$ %s\n' "$label" "$*" >> "$LOG"
    "$@" >> "$LOG" 2>&1 < /dev/null &
    local pid=$! i=0 frames="|/-\\" fifo=""
    if [ -t 1 ]; then
        # FIFO kept open read/write so reads time out instead of seeing EOF.
        fifo="$(mktemp -u)"; mkfifo "$fifo"; exec 9<>"$fifo"
        while kill -0 "$pid" 2>/dev/null; do printf '\r    [%s]    %s' "${frames:i++%4:1}" "$label"; read -r -t 0.15 <&9 || true; done
        exec 9<&-; rm -f "$fifo"
        printf '\r\e[K'
    fi
    if wait "$pid"; then ok "$label"; else printf '    %s[FAIL]%s %s\n' "$red" "$reset" "$label"; return 1; fi
}
on_err() {
    local rc=$? line=$1
    trap - ERR
    printf '\n%s[FAIL]%s "%s" stopped (exit %d, install.sh line %d).\n' "$red" "$reset" "$CURRENT" "$rc" "$line" >&2
    if [ "$LOG" != /dev/null ]; then
        printf '       Full log: %s\n       Last lines:\n' "$LOG" >&2
        tail -n 15 "$LOG" | sed 's/^/         /' >&2
    fi
    printf '       Fix the cause and run ./install.sh again: finished steps are skipped.\n' >&2
    exit "$rc"
}
trap 'on_err $LINENO' ERR

ask() { # ask "question" -> 0 for yes (default yes)
    $yes && return 0
    local a; read -r -p "    $1 [Y/n] " a; [[ -z "$a" || "$a" =~ ^[Yy] ]]
}
BACKUPS=()
backup() { # backup PATH: move it aside if it exists
    if [ -e "$1" ] || [ -L "$1" ]; then run mv "$1" "$1.bak.$STAMP"; $dry || BACKUPS+=("$1.bak.$STAMP"); info "backup: $1 -> $1.bak.$STAMP"; fi
}
sbackup() { # backup a root-owned PATH
    $dry && { info "backup: $1 (if present)"; return; }
    if sudo test -e "$1"; then run sudo cp -a "$1" "$1.bak.$STAMP"; BACKUPS+=("$1.bak.$STAMP"); info "backup: $1 -> $1.bak.$STAMP"; fi
}
list() { sed -e 's/#.*//' -e '/^\s*$/d' "$1"; }
has() { command -v "$1" >/dev/null 2>&1; }

# --------------------------------------------------------------------------- probe (read-only)
[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root (sudo is used when needed)"
if $full; then
    has pacman || die "rei installs packages with pacman (Arch or Arch-based). Elsewhere, install the packages in packages.txt yourself and run ./install.sh --links-only"
    has sudo || die "sudo is required: as root, pacman -S sudo and add yourself to the wheel group"
fi
distro="$( (. /etc/os-release 2>/dev/null && echo "${PRETTY_NAME:-Linux}") || echo Linux)"
if [ -n "${WAYLAND_DISPLAY:-}" ]; then session="Wayland (${XDG_CURRENT_DESKTOP:-unknown desktop})"
elif [ -n "${DISPLAY:-}" ]; then session="X11 (${XDG_CURRENT_DESKTOP:-unknown desktop})"
else session="TTY"; fi
laptop=false
for b in /sys/class/power_supply/BAT*; do [ -e "$b" ] && laptop=true; done
case "$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || true)" in 8|9|10|14|31|32) laptop=true ;; esac
bt=false
[ -n "$(ls -A /sys/class/bluetooth 2>/dev/null || true)" ] && bt=true
current_dm="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"
current_dm="$(basename "${current_dm:-none}" .service)"
# Another desktop on this machine (GNOME, KDE, ...): rei must not change its shell or look unasked.
other_de=false desktops=""
for s in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
    [ -e "$s" ] || continue
    case "$(basename "$s")" in hyprland*|Hyprland*) ;; *) other_de=true; desktops+="$(basename "$s" .desktop) " ;; esac
done
qs_dir="$HOME/.config/quickshell"
if [ -L "$qs_dir" ]; then qs_state="link to $(readlink "$qs_dir")"
elif [ -d "$qs_dir" ]; then qs_state="folder: $(ls "$qs_dir" 2>/dev/null | tr '\n' ' ')"
else qs_state="none"; fi
browsers=(zen-browser firefox brave chromium librewolf)
found_browser() { local b; for b in "${browsers[@]}"; do has "$b" && { echo "$b"; return; }; done; echo ""; }
browser="$(found_browser)"
fish="$(command -v fish || echo /usr/bin/fish)"
login_shell="$(getent passwd "$USER" | cut -d: -f7 || true)"

row() { printf '  %s%-12s%s %s\n' "$dim" "$1" "$reset" "$2"; }
yn() { if $1; then echo "${2:-yes}"; else echo "${3:-no}"; fi; }
printf '%srei installer%s\n\n' "$bold" "$reset"
row "System" "$distro, kernel $(uname -r)"
row "Session" "$session"
row "Hardware" "$(yn $laptop laptop desktop), Bluetooth $(yn $bt yes no)"
row "Login" "display manager: $current_dm"
desktops="${desktops% }"
row "Desktops" "${desktops:-none besides Hyprland}"
row "Quickshell" "$qs_state"
row "Browser" "${browser:-none found}"
$dry && printf '\n  %sDry run: nothing is changed.%s\n' "$yellow" "$reset"

# --------------------------------------------------------------------------- setup menu
# Defaults; --yes takes them as they are.
if [ -n "$browser" ]; then opt_browser=keep; elif $yes; then opt_browser=none; else opt_browser=firefox; fi
opt_ocr=false
if $laptop || $bt; then opt_hw=true; else opt_hw=false; fi
if [ "$current_dm" != none ]; then opt_dm=keep; elif $dm; then opt_dm=on; else opt_dm=off; fi
if [ "$login_shell" = "$fish" ]; then opt_fish=already; elif $other_de; then opt_fish=off; else opt_fish=on; fi

badge() { # badge VALUE
    case "$1" in
        on|true) printf '%s[ON]%s' "$green" "$reset" ;;
        off|false|none) printf '%s[OFF]%s' "$dim" "$reset" ;;
        *) printf '%s[%s]%s' "$blue" "$1" "$reset" ;;
    esac
}
browser_label() { case "$opt_browser" in keep) echo "keep $browser" ;; none) echo none ;; firefox) echo "Firefox (repo)" ;; zen) echo "Zen Browser (AUR)" ;; esac; }
menu_plain() {
    printf '\n%sSetup%s\n' "$bold" "$reset"
    printf '  1  %-46s %s\n' "Hyprland + Quickshell stack" "$(badge REQUIRED)"
    printf '  2  %-46s %s\n' "Web browser (Super+B)" "$(badge "$(browser_label)")"
    printf '  3  %-46s %s\n' "Text recognition, OCR (Super+Shift+X)" "$(badge $opt_ocr)"
    printf '  4  %-46s %s\n' "Bluetooth + power profiles services" "$(badge $opt_hw)"
    printf '  5  %-46s %s\n' "Login screen (greetd + tuigreet)" "$(badge "$([ "$opt_dm" = keep ] && echo "KEEP $current_dm" || echo $opt_dm)")"
    printf '  6  %-46s %s\n' "fish as login shell" "$(badge "$([ "$opt_fish" = already ] && echo ALREADY || echo $opt_fish)")"
}
change_row() { # change_row N: cycle row N. Used by the TUI (Space) and the plain menu (numbers).
    case "$1" in
        2) case "$opt_browser" in keep) warn "$browser is installed: nothing to choose" ;;
               none) opt_browser=firefox ;; firefox) opt_browser=zen ;; zen) opt_browser=none ;; esac ;;
        3) if $opt_ocr; then opt_ocr=false; else opt_ocr=true; fi ;;
        4) if $opt_hw; then opt_hw=false; else opt_hw=true; fi ;;
        5) case "$opt_dm" in keep) warn "$current_dm stays: pick the Hyprland session there" ;;
               on) opt_dm=off ;; off) opt_dm=on ;; esac ;;
        6) case "$opt_fish" in already) warn "fish is already your login shell" ;;
               on) opt_fish=off ;; off) opt_fish=on ;; esac
           [ "$opt_fish" = on ] && $other_de && warn "the login shell is shared with ${desktops% }" ;;
        1) warn "required" ;;
    esac
}
menu_tui() { # In-place menu on a real terminal: up/down or j/k moves, Space changes the row,
             # Enter on [ Start Installation ] installs, q quits. Returns 0 = install, 1 = quit.
    local sel=6 key tail drawn=0
    trap 'printf "\e[?25h"' EXIT INT TERM
    printf '\e[?25l' # hide cursor
    printf '\e[s' # save cursor at the menu top; every redraw returns here, so no line-count math
    while true; do
        [ "$drawn" = 1 ] && printf '\e[u\e[J' # restore + clear below, only after the first draw
        printf '%sSetup%s  %sup/down or j/k, space = change, enter = start%s\e[K\n' "$bold" "$reset" "$dim" "$reset"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 0 ] && echo '>' || echo ' ')" "Hyprland + Quickshell stack" "$(badge REQUIRED)"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 1 ] && echo '>' || echo ' ')" "Web browser (Super+B)" "$(badge "$(browser_label)")"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 2 ] && echo '>' || echo ' ')" "Text recognition, OCR (Super+Shift+X)" "$(badge $opt_ocr)"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 3 ] && echo '>' || echo ' ')" "Bluetooth + power profiles services" "$(badge $opt_hw)"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 4 ] && echo '>' || echo ' ')" "Login screen (greetd + tuigreet)" "$(badge "$([ "$opt_dm" = keep ] && echo "KEEP $current_dm" || echo $opt_dm)")"
        printf '    %s %-46s %s\e[K\n' "$([ "$sel" = 5 ] && echo '>' || echo ' ')" "fish as login shell" "$(badge "$([ "$opt_fish" = already ] && echo ALREADY || echo $opt_fish)")"
        printf '    %s [ Start Installation ]\e[K\n' "$([ "$sel" = 6 ] && echo '>' || echo ' ')"
        printf '  q quits.\e[K'
        drawn=1
        # read -n1 strips the newline from Enter, so an empty key means Enter too.
        IFS= read -rsn1 key || { printf '\e[?25h'; return 1; }
        case "$key" in
            q|Q) printf '\e[?25h'; return 1 ;;
            j) sel=$(( sel < 6 ? sel + 1 : 6 )) ;;
            k) sel=$(( sel > 0 ? sel - 1 : 0 )) ;;
            ' ') [ "$sel" -lt 6 ] && change_row $((sel + 1)) >/dev/null 2>&1 ;;
            ""|$'\n'|$'\r') [ "$sel" = 6 ] && { printf '\e[?25h'; trap - EXIT INT TERM; return 0; }
                         change_row $((sel + 1)) >/dev/null 2>&1; sel=6 ;;
            $'\e')
                IFS= read -rsn1 -t 0.05 tail || tail=""
                if [ "$tail" = "[" ]; then
                    IFS= read -rsn1 -t 0.05 key || key=""
                    case "$key" in A) sel=$(( sel > 0 ? sel - 1 : 0 )) ;; B) sel=$(( sel < 6 ? sel + 1 : 6 )) ;; esac
                fi ;;
        esac
    done
}
# TUI only on a real terminal. Piped stdin, --dry-run and --yes keep the plain menu / no menu.
if $full && ! $yes && [ -t 0 ] && [ -t 1 ] && ! $dry; then
    menu_tui || exit 0
elif $full; then
    # Fallback numbered menu (piped stdin): numbers change rows, Enter installs, q quits.
    if ! $yes && [ -t 0 ]; then
        while true; do
            menu_plain
            read -r -p "    Number to change, Enter to install, q to quit: " c || break
            case "$c" in
                "") break ;;
                q|Q) exit 0 ;;
                [1-6]) change_row "$c" ;;
                *) warn "unknown choice: $c" ;;
            esac
        done
    else
        menu_plain
    fi
fi

if $full; then
    $dry || sudo -v || die "sudo failed"
    # The sudo keep-alive below runs sleep: a pacman -Syu mid-glibc-upgrade can take it away. It runs in
    # its own subshell and already ignores errors, so that is safe; the spinner in task() never does.
    if ! $dry; then (while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done) 2>/dev/null & fi
    [ "$LOG" != /dev/null ] && info "Build output: $LOG"
    # A crashed pacman leaves db.lck behind and blocks every later run. Remove it only when no
    # pacman process runs: if one does, the lock is live and removing it would corrupt the database.
    if [ -e /var/lib/pacman/db.lck ] && ! pgrep -x pacman >/dev/null 2>&1; then
        if $dry; then info "stale pacman lock would be removed: /var/lib/pacman/db.lck"
        else warn "stale pacman lock found and removed: /var/lib/pacman/db.lck"; run sudo rm -f /var/lib/pacman/db.lck; fi
    fi
fi

# --------------------------------------------------------------------------- packages
if $full; then
    step "System upgrade"
    # A full upgrade first: installing on top of an outdated system is a partial upgrade.
    task "pacman -Syu (and base-devel, git)" sudo pacman -Syu --needed --noconfirm base-devel git

    step "Core packages"
    extra=()
    [ "$opt_browser" = firefox ] && extra+=(firefox)
    $opt_ocr && extra+=(tesseract tesseract-data-eng)
    # The login screen is installed here, before NetworkManager is enabled (step 4).
    [ "$opt_dm" = on ] && extra+=(greetd greetd-tuigreet)
    # Only what is missing: pacman -T honours provides, so an installed -git variant counts.
    # shellcheck disable=SC2046 # one package per word
    mapfile -t missing < <(pacman -T $(list "$REPO_DIR/packages.txt") "${extra[@]}" || true)
    if [ ${#missing[@]} -gt 0 ]; then task "install ${#missing[@]} packages" sudo pacman -S --needed --noconfirm "${missing[@]}"
    else ok "all $(list "$REPO_DIR/packages.txt" | wc -l) packages installed"; fi

    step "AUR packages"
    aur=""
    for h in paru yay; do has "$h" && { aur="$h"; break; }; done
    if [ -z "$aur" ]; then
        tmp="$(mktemp -d)"
        task "download yay-bin" git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
        task "build yay-bin (AUR helper)" bash -c 'cd "$1" && makepkg -si --noconfirm' _ "$tmp/yay-bin"
        rm -rf "$tmp"
        aur=yay
    fi
    info "AUR helper: $aur"
    aur_extra=()
    [ "$opt_browser" = zen ] && aur_extra+=(zen-browser-bin)
    # shellcheck disable=SC2046 # one package per word
    mapfile -t missing < <(pacman -T $(list "$REPO_DIR/packages-aur.txt") "${aur_extra[@]}" || true)
    if [ ${#missing[@]} -gt 0 ]; then task "build ${missing[*]}" "$aur" -S --needed --noconfirm "${missing[@]}"
    else ok "AUR packages installed"; fi

    step "Services and login screen"
    case "$opt_dm" in
        keep) skip "keeping $current_dm: pick the Hyprland session there" ;;
        off) skip "no login screen: log in on a TTY and run start-hyprland" ;;
        on)
            sbackup /etc/greetd/config.toml
            conf='[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --remember-session --asterisks --cmd start-hyprland"
user = "greeter"
'
            if $dry; then info "write /etc/greetd/config.toml (tuigreet, starts start-hyprland)"; else printf '%s' "$conf" | sudo tee /etc/greetd/config.toml >/dev/null; fi
            run sudo systemctl enable -q greetd.service
            ok "greetd + tuigreet show on boot" ;;
    esac
    # archinstall may have set up iwd or systemd-networkd: starting NetworkManager now would fight
    # them for the Wi-Fi card and could drop the connection mid-install. Then it starts at boot.
    if systemctl is-active -q iwd.service || systemctl is-active -q systemd-networkd.service; then
        run sudo systemctl enable -q NetworkManager.service
        warn "iwd or systemd-networkd is running: NetworkManager starts after the reboot."
        warn "Disable the old one then: sudo systemctl disable --now iwd systemd-networkd"
    else
        run sudo systemctl enable -q --now NetworkManager.service
        ok "NetworkManager"
    fi
    if $opt_hw; then
        run sudo systemctl enable -q --now bluetooth.service
        run sudo systemctl enable -q --now power-profiles-daemon.service
        ok "Bluetooth and power profiles"
    else
        skip "Bluetooth and power profiles (enable later: sudo systemctl enable --now bluetooth power-profiles-daemon)"
    fi
    # PipeWire and WirePlumber are socket/user units, enabled by their packages.
    case "$opt_fish" in
        already) ok "login shell: fish" ;;
        on) run sudo chsh -s "$fish" "$USER"; ok "login shell: fish" ;;
        off) skip "login shell unchanged (kitty still opens fish)" ;;
    esac
fi

# --------------------------------------------------------------------------- configs
step "Dotfiles and links"
link() { # link <repo source> <target>
    local src="$1" dst="$2"
    [ -e "$src" ] || { warn "skip: $src (not in repo)"; return; }
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then ok "$dst"; return; fi
    backup "$dst"
    run ln -s "$src" "$dst"
    ok "link: $dst -> $src"
}
# fish keeps per-user state (fish_variables, frozen conf.d files) inside ~/.config/fish, so that folder
# must be a real directory, not a link into the shared repo. Link the tracked files in; seed conf.d
# copies once (later edits stay per user, even through repo updates). A link from an older install is
# replaced, keeping its state: the linked fish_variables (universal variables) and any frozen files.
link_fish() {
    local src="$REPO_DIR/config/fish" dst="$HOME/.config/fish"
    if [ -L "$dst" ]; then
        local old; old="$(readlink "$dst")"
        if [ "$old" = "$src" ]; then
            info "fish: migrating ~/.config/fish from repo link to per-user folder"
            local mig="$HOME/.config/.fish-rei-mig.$$"
            if $dry; then info "replace link $dst with a folder; link config.fish; copy state and conf.d files"; return; fi
            run mkdir -p "$mig/conf.d"
            [ -f "$dst/config.fish" ] && run ln -s "$src/config.fish" "$mig/config.fish"
            for f in "$src"/conf.d/*.fish; do run cp "$f" "$mig/conf.d/"; done
            [ -f "$dst/fish_variables" ] && run cp -a "$dst/fish_variables" "$mig/fish_variables"
            run : > "$mig/.rei-migrated"
            run rm "$dst"
            run mv "$mig" "$dst"
            ok "fish: per-user folder created"; return
        fi
        # A link to somewhere else: move it aside, then make a real folder below.
        backup "$dst"
    fi
    [ -d "$dst" ] && [ ! -L "$dst" ] && {
        # Real (per-user or own) folder: only fill in missing tracked files; never overwrite the user's.
        run mkdir -p "$dst/conf.d"
        [ -e "$dst/config.fish" ] || { run ln -s "$src/config.fish" "$dst/config.fish"; ok "link: $dst/config.fish -> $src/config.fish"; }
        for f in "$src"/conf.d/*.fish; do
            [ -e "$dst/conf.d/$(basename "$f")" ] || { run cp "$f" "$dst/conf.d/"; ok "copy: $dst/conf.d/$(basename "$f")"; }
        done
        return
    }
    # No fish folder yet: make one and link the tracked files in.
    run mkdir -p "$dst/conf.d"; run ln -s "$src/config.fish" "$dst/config.fish"
    for f in "$src"/conf.d/*.fish; do run cp "$f" "$dst/conf.d/"; done
    if ! $dry; then : > "$dst/.rei-migrated"; fi
    ok "fish: per-user folder created"
}
run mkdir -p "$HOME/.config"
for dir in hypr kitty matugen; do link "$REPO_DIR/config/$dir" "$HOME/.config/$dir"; done
link_fish
# wlogout was replaced by the shell's session menu: drop the old link into this repo.
[ "$(readlink "$HOME/.config/wlogout" 2>/dev/null)" = "$REPO_DIR/config/wlogout" ] && run rm "$HOME/.config/wlogout"
link "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"
# ~/.config/quickshell may itself be a symlink into another dotfiles repo: replace it with a real dir.
if [ -L "$qs_dir" ]; then
    warn "~/.config/quickshell links to $(readlink "$qs_dir"): another shell setup will stop loading"
    ask "Move it aside (to ~/.config/quickshell.bak.$STAMP)?" || die "stopped: ~/.config/quickshell left as it is"
    backup "$qs_dir"
fi
run mkdir -p "$qs_dir"
link "$REPO_DIR/config/quickshell/rei" "$qs_dir/rei"

# GTK 3/4 and Qt read their colors from the matugen output in ~/.cache/rei (see look.sh).
write() { # write PATH CONTENT: replace PATH (backed up) unless it already has CONTENT
    if [ -f "$1" ] && [ "$(cat "$1")" = "$2" ]; then ok "$1"; return; fi
    backup "$1"
    run mkdir -p "$(dirname "$1")"
    if $dry; then info "write $1"; else printf '%s\n' "$2" > "$1"; ok "write: $1"; fi
}
gtk="/* rei: colors from matugen (~/.cache/rei/gtk.css), regenerated with the wallpaper. */
@import url(\"file://$HOME/.cache/rei/gtk.css\");"
write "$HOME/.config/gtk-3.0/gtk.css" "$gtk"
write "$HOME/.config/gtk-4.0/gtk.css" "$gtk"
# qt6ct.conf: only when missing or different apart from icon_theme (look.sh rewrites that line).
qt="$HOME/.config/qt6ct/qt6ct.conf"
qtconf="[Appearance]
color_scheme_path=$HOME/.cache/rei/qt6ct-colors.conf
custom_palette=true
icon_theme=Papirus-Dark
standard_dialogs=xdgdesktopportal
style=Fusion

[Fonts]
fixed=\"JetBrainsMono Nerd Font,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"
general=\"Noto Sans,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\""
if [ -f "$qt" ] && [ "$(grep -v '^icon_theme=' "$qt")" = "$(grep -v '^icon_theme=' <<<"$qtconf")" ]; then
    ok "$qt"
else
    write "$qt" "$qtconf"
fi
# Per-user overrides (like end-4's custom/): updates to the repo never touch ~/.config/rei/.
# Starter files, written only when missing; hypr/hyprland.lua loads them after rei's defaults.
stub() { # stub NAME CONTENT
    local f="$HOME/.config/rei/$1"
    [ -f "$f" ] && return
    run mkdir -p "$HOME/.config/rei"
    run chmod 700 "$HOME/.config/rei"
    if $dry; then info "write $f"; else printf '%s\n' "$2" > "$f"; ok "write: $f"; fi
}
stub hyprland.lua '-- Your own Hyprland settings, loaded last (after windowrules.lua and autostart.lua).
-- rei updates never change this file. Examples:
-- hl.config({ general = { gaps_out = 10 } })
-- hl.bind("SUPER + G", hl.dsp.exec_cmd("gimp"))'
stub windowrules.lua '-- Your own window rules, loaded after rei'"'"'s (hypr/windowrules.lua). Examples:
-- hl.window_rule({ match = { class = "^(org.gnome.Calculator)$" }, float = true, center = true })
-- hl.window_rule({ match = { class = "^(steam)$" }, workspace = "5" })'
stub autostart.lua '-- Apps to start with Hyprland, after rei'"'"'s own (hypr/autostart.lua). Example:
-- hl.on("hyprland.start", function()
--     hl.exec_cmd("nextcloud --background")
-- end)'

# btop: the wallpaper theme from matugen ("rei") and a transparent background. A real file, not a
# link: btop rewrites it on exit. Seeded when missing; an existing one gets the two keys set
# (backed up first, only if they change).
btop="$HOME/.config/btop/btop.conf"
if [ -L "$btop" ]; then
    warn "btop.conf is a link ($(readlink "$btop")): left as it is"
else
    [ -e "$btop" ] || { run mkdir -p "$(dirname "$btop")"; run cp "$REPO_DIR/config/btop/btop.conf" "$btop"; }
    if [ -e "$btop" ] && grep -qx 'color_theme = "rei"' "$btop" && grep -qix 'theme_background = false' "$btop"; then
        ok "btop: rei theme"
    else
        if [ -e "$btop" ]; then run cp -a "$btop" "$btop.bak.$STAMP"; $dry || BACKUPS+=("$btop.bak.$STAMP"); fi
        for kv in 'color_theme = "rei"' 'theme_background = false'; do
            key="${kv%% *}"
            if grep -q "^${key}[[:space:]]*=" "$btop" 2>/dev/null; then run sed -i "s|^${key}[[:space:]]*=.*|$kv|" "$btop"
            elif $dry; then info "append to $btop: $kv"
            else printf '%s\n' "$kv" >> "$btop"; fi
        done
        ok "btop: rei theme set in $btop"
    fi
fi

# --------------------------------------------------------------------------- first boot
step "Theme and cache"
run chmod +x "$REPO_DIR"/config/quickshell/rei/scripts/*.sh "$REPO_DIR"/config/matugen/wallpaper.sh \
    "$REPO_DIR"/config/hypr/scripts/*.sh "$REPO_DIR"/scripts/*.sh "$REPO_DIR"/update.sh
has xdg-user-dirs-update && run xdg-user-dirs-update
run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
# Private on a shared machine: clipboard previews, screen time, avatar, settings.
run chmod 700 "$HOME/.cache/rei" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
ok "~/.cache/rei, ~/.config/rei, ~/.local/share/rei are private (0700)"
if has matugen; then
    if [ -s "$HOME/.cache/rei/colors.json" ]; then ok "palette exists"
    else run "$REPO_DIR/config/matugen/wallpaper.sh" --palette && ok "palette: default colors"; fi
    # look.sh sets GTK theme, icons and cursor through gsettings, which GNOME itself also uses.
    $other_de && warn "another desktop is installed: GNOME and GTK apps there take rei's theme, icons and cursor"
    if run "$REPO_DIR/config/quickshell/rei/scripts/look.sh" apply; then ok "GTK, Qt, icons and cursor"
    else warn "look.sh: some settings need the desktop session; they apply at login"; fi
else
    warn "matugen is not installed: run ./install.sh (without --links-only) or install packages.txt"
fi

# --------------------------------------------------------------------------- summary
CURRENT="summary"
version() { pacman -Q "$1" 2>/dev/null | cut -d' ' -f2 || true; }
hypr_v="$(version hyprland)" qs_v="$(version quickshell)"
browser_now="$(found_browser)"
[ -z "$browser_now" ] && $dry && [ "$opt_browser" != none ] && browser_now="$(browser_label) (after install)"
case "${opt_dm:-}" in on) dm_now="greetd + tuigreet" ;; keep) dm_now="$current_dm (kept)" ;; *) dm_now="none: run start-hyprland on a TTY" ;; esac
$full || dm_now="$current_dm"
shell_now="$(getent passwd "$USER" | cut -d: -f7 || true)"
[ "${opt_fish:-}" = on ] && $dry && shell_now="$fish (after install)"
line() { printf '  %s│%s %-12s %-47s %s│%s\n' "$dim" "$reset" "$1" "${2:0:47}" "$dim" "$reset"; }
rule() { printf '  %s%s%s\n' "$dim" "$1" "$reset"; }
echo
rule "┌──────────────────────────────────────────────────────────────┐"
line "rei" "$($dry && echo "dry run: nothing changed" || echo "installed")"
rule "├──────────────────────────────────────────────────────────────┤"
line "Compositor" "Hyprland ${hypr_v:-not installed}"
line "Shell" "Quickshell ${qs_v:-not installed}"
line "Browser" "${browser_now:-none (Super+B opens the default browser)}"
line "Login" "$dm_now"
line "Login shell" "${shell_now:-unknown}"
if [ ${#BACKUPS[@]} -gt 0 ]; then line "Backups" "${#BACKUPS[@]} moved to *.bak.$STAMP"; for b in "${BACKUPS[@]}"; do line "" "${b/#$HOME/\~}"; done; fi
[ "$LOG" != /dev/null ] && line "Log" "${LOG/#$HOME/\~}"
rule "├──────────────────────────────────────────────────────────────┤"
line "Super+Return" "Terminal"
line "Super+Space" "Apps and files"
line "Super+A" "Control Center"
line "Super+I" "Settings (wallpaper, look, apps)"
line "Super+/" "Every shortcut"
line "Super+L" "Lock"
rule "└──────────────────────────────────────────────────────────────┘"
info "Wallpapers go in ~/Pictures/Wallpapers; pick one in Settings."

if $full && ! $dry; then
    if [ "$session" = TTY ]; then
        if ! $yes && ask "Reboot now?"; then sudo systemctl reboot; fi
        info "Reboot when ready: sudo systemctl reboot"
    elif [ "${XDG_CURRENT_DESKTOP:-}" = Hyprland ]; then
        info "Already in Hyprland: log out and back in, or run hyprctl reload and ~/.config/quickshell/rei/scripts/shell.sh"
    else
        info "Log out, then choose Hyprland at the login screen."
    fi
fi
