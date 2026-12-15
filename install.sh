#!/usr/bin/env bash
# Install rei on Arch Linux (or an Arch-based distro):
# packages (pacman + AUR), services, login screen, shell, config links, and theme.
#
#   ./install.sh               interactive setup menu, then install
#   ./install.sh --links-only  only link configs into ~/.config and prepare theme cache
#   ./install.sh --dry-run     preview menu and every step with zero filesystem changes
#   ./install.sh --yes         non-interactive defaults (no TUI menu)
#   ./install.sh --no-dm       skip greetd + tuigreet login screen setup
#   ./install.sh --help        show this help
set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%s)"

full=true
dry=false
yes=false
dm=true

for arg in "$@"; do
    case "$arg" in
        --links-only) full=false ;;
        --dry-run) dry=true ;;
        --yes|-y) yes=true ;;
        --no-dm) dm=false ;;
        -h|--help)
            sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            printf 'install.sh: unknown option: %s (see --help)\n' "$arg" >&2
            exit 1
            ;;
    esac
done

# --------------------------------------------------------------------------- output & traps
if [ -t 1 ]; then
    bold=$'\033[1m'
    dim=$'\033[2m'
    green=$'\033[32m'
    yellow=$'\033[33m'
    red=$'\033[31m'
    blue=$'\033[34m'
    reset=$'\033[0m'
else
    bold="" dim="" green="" yellow="" red="" blue="" reset=""
fi

STEP_N=0
STEPS=2
$full && STEPS=6
CURRENT="setup"
LOG="/dev/null"
BACKUPS=()

restore_cursor() {
    if [ -t 1 ]; then
        printf '\033[?25h'
    fi
}

cleanup() {
    restore_cursor
}

on_signal() {
    restore_cursor
    printf '\n' >&2
    exit 130
}

on_err() {
    local rc=$?
    local line=$1
    trap - ERR
    restore_cursor
    printf '\n%s[FAIL]%s "%s" stopped (exit %d, line %d).\n' \
        "$red" "$reset" "$CURRENT" "$rc" "$line" >&2
    if [ "$LOG" != "/dev/null" ] && [ -f "$LOG" ]; then
        printf '       Log: %s\n' "$LOG" >&2
    fi
    exit "$rc"
}

trap cleanup EXIT
trap on_signal INT TERM
trap 'on_err $LINENO' ERR

step() {
    STEP_N=$((STEP_N + 1))
    CURRENT="$*"
    local bar="" i
    for ((i = 1; i <= STEPS; i++)); do
        if [ "$i" -le "$STEP_N" ]; then bar+="━"; else bar+="─"; fi
    done
    printf '\n%s[%d/%d]%s %s%s%s  %s%s%s\n' \
        "$bold$blue" "$STEP_N" "$STEPS" "$reset" "$blue" "$bar" "$reset" "$bold" "$*" "$reset"
}
info() { printf '    %s\n' "$*"; }
ok() { printf '    %s[OK]%s   %s\n' "$green" "$reset" "$*"; }
skip() { printf '    %s[SKIP]%s %s\n' "$dim" "$*" "$reset"; }
warn() { printf '    %s[WARN]%s %s\n' "$yellow" "$reset" "$*"; }
die() { printf '%s[FAIL]%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

spin() {
    local label="$1"; shift
    if $dry; then
        printf '    %s[DRY]%s  $ %s\n' "$blue" "$reset" "$*"
        return 0
    fi
    if ! [ -t 1 ]; then
        "$@" >> "$LOG" 2>&1
        ok "$label"
        return 0
    fi
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0 start=$SECONDS elapsed=0 pid rc=0
    printf '\033[?25l'
    "$@" >> "$LOG" 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        elapsed=$((SECONDS - start))
        printf '\r    %s%s%s %s %s(%ds)%s\033[K' \
            "$blue" "${frames[$((i % ${#frames[@]}))]}" "$reset" "$label" "$dim" "$elapsed" "$reset"
        i=$((i + 1))
        sleep 0.1
    done
    wait "$pid" || rc=$?
    restore_cursor
    elapsed=$((SECONDS - start))
    if [ "$rc" -eq 0 ]; then
        printf '\r    %s[OK]%s   %s %s(%ds)%s\033[K\n' "$green" "$reset" "$label" "$dim" "$elapsed" "$reset"
    else
        printf '\r    %s[FAIL]%s %s %s(%ds)%s\033[K\n' "$red" "$reset" "$label" "$dim" "$elapsed" "$reset"
        [ "$LOG" != "/dev/null" ] && [ -s "$LOG" ] && tail -n 15 "$LOG" >&2
        return "$rc"
    fi
}

run() {
    if $dry; then
        printf '    %s$ %s%s\n' "$dim" "$*" "$reset"
    else
        "$@"
    fi
}

drain_stdin() {
    while IFS= read -rsn1 -t 0.01 _ 2>/dev/null; do :; done
    restore_cursor
}

if ! $dry; then
    mkdir -p "$HOME/.local/share/rei"
    chmod 700 "$HOME/.local/share/rei"
    LOG="$HOME/.local/share/rei/install-$STAMP.log"
    : > "$LOG"
fi

ask() {
    ($yes || $dry) && return 0
    local reply=""
    drain_stdin
    read -r -p "    $1 [Y/n] " reply || return 1
    [[ -z "$reply" || "$reply" =~ ^[Yy] ]]
}

backup() {
    local target="$1"
    if [ -e "$target" ] || [ -L "$target" ]; then
        if $dry; then
            info "would backup: $target -> $target.bak.$STAMP"
        else
            mv "$target" "$target.bak.$STAMP"
            BACKUPS+=("$target.bak.$STAMP")
            info "backup: $target -> $target.bak.$STAMP"
        fi
    fi
}

sbackup() {
    local target="$1"
    if $dry; then
        info "would backup (if present): $target -> $target.bak.$STAMP"
        return 0
    fi
    if sudo test -e "$target"; then
        sudo cp -a "$target" "$target.bak.$STAMP"
        BACKUPS+=("$target.bak.$STAMP")
        info "backup: $target -> $target.bak.$STAMP"
    fi
}

list_pkgs() {
    sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$1"
}

has() {
    command -v "$1" >/dev/null 2>&1
}

pacman_preflight() {
    if [ -e /var/lib/pacman/db.lck ]; then
        if ! pgrep -x pacman >/dev/null 2>&1; then
            if $dry; then
                info "would remove stale pacman lock: /var/lib/pacman/db.lck"
                info "would clean interrupted downloads: /var/cache/pacman/pkg/download-*"
            else
                warn "stale pacman lock found; removing /var/lib/pacman/db.lck"
                sudo rm -f /var/lib/pacman/db.lck
                sudo rm -rf /var/cache/pacman/pkg/download-*
            fi
        else
            die "another pacman process is currently running"
        fi
    fi
}

run_pacman() {
    if $dry; then
        printf '    %s[DRY]%s  $ sudo pacman %s\n' "$blue" "$reset" "$*"
        return 0
    fi
    pacman_preflight
    drain_stdin
    printf '\n$ sudo pacman %s\n' "$*" >> "$LOG"
    sudo pacman "$@" 2>&1 | tee -a "$LOG"
}

# --------------------------------------------------------------------------- system probe
[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root (sudo is used when needed)"

if $full; then
    has pacman || die "pacman is required (Arch or Arch-based). Otherwise run ./install.sh --links-only"
    has sudo || die "sudo is required"
fi

distro="Linux"
if [ -r /etc/os-release ]; then
    distro="$(sed -n 's/^PRETTY_NAME=//p' /etc/os-release | head -n 1 | tr -d '"')"
    distro="${distro:-Linux}"
fi

if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    session="Wayland (${XDG_CURRENT_DESKTOP:-unknown desktop})"
elif [ -n "${DISPLAY:-}" ]; then
    session="X11 (${XDG_CURRENT_DESKTOP:-unknown desktop})"
else
    session="TTY"
fi

laptop=false
for bat in /sys/class/power_supply/BAT*; do
    [ -e "$bat" ] && laptop=true
done
case "$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || true)" in
    8|9|10|14|31|32) laptop=true ;;
esac

bt=false
if [ -d /sys/class/bluetooth ] && [ -n "$(ls -A /sys/class/bluetooth 2>/dev/null || true)" ]; then
    bt=true
fi

current_dm="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"
current_dm="$(basename "${current_dm:-none}" .service)"

other_de=false
desktops=""
for s in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
    [ -e "$s" ] || continue
    case "$(basename "$s")" in
        hyprland*|Hyprland*) ;;
        *)
            other_de=true
            desktops+="$(basename "$s" .desktop) "
            ;;
    esac
done
desktops="${desktops% }"

qs_dir="$HOME/.config/quickshell"
if [ -L "$qs_dir" ]; then
    qs_state="link to $(readlink "$qs_dir")"
elif [ -d "$qs_dir" ]; then
    qs_state="folder: $(find "$qs_dir" -mindepth 1 -maxdepth 1 -printf '%f ' 2>/dev/null || true)"
else
    qs_state="none"
fi

browsers=(zen-browser firefox brave chromium librewolf)
found_browser() {
    local b
    for b in "${browsers[@]}"; do
        if has "$b"; then
            printf '%s\n' "$b"
            return 0
        fi
    done
    printf '\n'
}
browser="$(found_browser)"
fish_bin="$(command -v fish || printf '/usr/bin/fish')"
login_shell="$(getent passwd "$USER" | cut -d: -f7 || true)"

print_banner() {
    printf '  %s╭──────────────────────────────────────────────────────────────╮%s\n' "$dim" "$reset"
    printf '  %s│%s  %srei%s  %s零%s   %-50s%s│%s\n' "$dim" "$reset" "$bold" "$reset" "$blue" "$reset" "lightweight hyprland + quickshell desktop" "$dim" "$reset"
    printf '  %s╰──────────────────────────────────────────────────────────────╯%s\n\n' "$dim" "$reset"
}

print_probe() {
    print_banner
    printf '  %s%-12s%s %s\n' "$dim" "System" "$reset" "$distro, kernel $(uname -r)"
    printf '  %s%-12s%s %s\n' "$dim" "Session" "$reset" "$session"
    printf '  %s%-12s%s %s, Bluetooth %s\n' "$dim" "Hardware" "$reset" \
        "$($laptop && echo laptop || echo desktop)" "$($bt && echo yes || echo no)"
    printf '  %s%-12s%s display manager: %s\n' "$dim" "Login" "$reset" "$current_dm"
    printf '  %s%-12s%s %s\n' "$dim" "Desktops" "$reset" "${desktops:-none besides Hyprland}"
    printf '  %s%-12s%s %s\n' "$dim" "Quickshell" "$reset" "$qs_state"
    printf '  %s%-12s%s %s\n' "$dim" "Browser" "$reset" "${browser:-none found}"
    if $dry; then
        printf '\n  %sDry run: nothing will be changed.%s\n' "$yellow" "$reset"
    fi
}

# --------------------------------------------------------------------------- setup options
if [ -n "$browser" ]; then
    opt_browser="keep"
elif $yes; then
    opt_browser="none"
else
    opt_browser="firefox"
fi
opt_ocr=false
if $laptop || $bt; then opt_hw=true; else opt_hw=false; fi
if [ "$current_dm" != "none" ]; then
    opt_dm="keep"
elif $dm; then
    opt_dm="on"
else
    opt_dm="off"
fi
if [ "$login_shell" = "$fish_bin" ]; then
    opt_fish="already"
elif $other_de; then
    opt_fish="off"
else
    opt_fish="on"
fi

badge() {
    case "$1" in
        on|true) printf '%s[ON]%s' "$green" "$reset" ;;
        off|false|none) printf '%s[OFF]%s' "$dim" "$reset" ;;
        *) printf '%s[%s]%s' "$blue" "$1" "$reset" ;;
    esac
}

browser_label() {
    case "$opt_browser" in
        keep) printf 'keep %s' "$browser" ;;
        none) printf 'none' ;;
        firefox) printf 'Firefox (repo)' ;;
        zen) printf 'Zen Browser (AUR)' ;;
    esac
}

change_row() {
    local row_idx="$1"
    case "$row_idx" in
        0) ;;
        1)
            case "$opt_browser" in
                keep) ;;
                none) opt_browser="firefox" ;;
                firefox) opt_browser="zen" ;;
                zen) opt_browser="none" ;;
            esac
            ;;
        2)
            if $opt_ocr; then opt_ocr=false; else opt_ocr=true; fi
            ;;
        3)
            if $opt_hw; then opt_hw=false; else opt_hw=true; fi
            ;;
        4)
            case "$opt_dm" in
                keep) ;;
                on) opt_dm="off" ;;
                off) opt_dm="on" ;;
            esac
            ;;
        5)
            case "$opt_fish" in
                already) ;;
                on) opt_fish="off" ;;
                off) opt_fish="on" ;;
            esac
            ;;
    esac
}

draw_menu_tui() {
    local sel="$1"
    local dm_label fish_label
    dm_label="$([ "$opt_dm" = "keep" ] && printf 'KEEP %s' "$current_dm" || printf '%s' "$opt_dm")"
    fish_label="$([ "$opt_fish" = "already" ] && printf 'ALREADY' || printf '%s' "$opt_fish")"

    printf '\033[2J\033[H'
    print_banner
    printf '  %sUp/Down or j/k · Space = toggle · Enter = start · q = quit%s\033[K\n' "$dim" "$reset"
    if $dry; then
        printf '%sDry run: preview only, no filesystem changes.%s\033[K\n' "$yellow" "$reset"
    else
        printf '\033[K\n'
    fi
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 0 ] && echo '>' || echo ' ')" "Hyprland + Quickshell stack" "$(badge REQUIRED)"
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 1 ] && echo '>' || echo ' ')" "Web browser (Super+B)" "$(badge "$(browser_label)")"
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 2 ] && echo '>' || echo ' ')" "Text recognition, OCR (Super+Shift+X)" "$(badge "$opt_ocr")"
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 3 ] && echo '>' || echo ' ')" "Bluetooth + power profiles services" "$(badge "$opt_hw")"
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 4 ] && echo '>' || echo ' ')" "Login screen (greetd + tuigreet)" "$(badge "$dm_label")"
    printf '  %s %-46s %s\033[K\n' "$([ "$sel" -eq 5 ] && echo '>' || echo ' ')" "fish as login shell" "$(badge "$fish_label")"
    printf '\033[K\n'
    printf '  %s [ Start Installation ]\033[K\n' "$([ "$sel" -eq 6 ] && echo '>' || echo ' ')"
}

menu_tui() {
    local sel=0
    local key=""
    local rest=""

    printf '\033[?25l'
    while true; do
        draw_menu_tui "$sel"
        IFS= read -rsn1 key || true
        if [[ "$key" == $'\x1b' ]]; then
            IFS= read -rsn2 -t 0.05 rest || true
            key+="$rest"
        fi
        case "$key" in
            q|Q)
                restore_cursor
                printf '\n'
                return 1
                ;;
            $'\x1b[A'|k)
                sel=$(( sel > 0 ? sel - 1 : 0 ))
                ;;
            $'\x1b[B'|j)
                sel=$(( sel < 6 ? sel + 1 : 6 ))
                ;;
            ' ')
                if [ "$sel" -lt 6 ]; then
                    change_row "$sel"
                else
                    restore_cursor
                    printf '\n'
                    return 0
                fi
                ;;
            ""|$'\r')
                restore_cursor
                printf '\n'
                return 0
                ;;
        esac
    done
}

menu_plain() {
    local dm_label fish_label
    dm_label="$([ "$opt_dm" = "keep" ] && printf 'KEEP %s' "$current_dm" || printf '%s' "$opt_dm")"
    fish_label="$([ "$opt_fish" = "already" ] && printf 'ALREADY' || printf '%s' "$opt_fish")"

    printf '\n%sSetup%s\n' "$bold" "$reset"
    printf '  1  %-46s %s\n' "Hyprland + Quickshell stack" "$(badge REQUIRED)"
    printf '  2  %-46s %s\n' "Web browser (Super+B)" "$(badge "$(browser_label)")"
    printf '  3  %-46s %s\n' "Text recognition, OCR (Super+Shift+X)" "$(badge "$opt_ocr")"
    printf '  4  %-46s %s\n' "Bluetooth + power profiles services" "$(badge "$opt_hw")"
    printf '  5  %-46s %s\n' "Login screen (greetd + tuigreet)" "$(badge "$dm_label")"
    printf '  6  %-46s %s\n' "fish as login shell" "$(badge "$fish_label")"
}

if $full && ! $yes && [ -t 0 ] && [ -t 1 ]; then
    menu_tui || exit 0
    print_probe
else
    print_probe
    $full && menu_plain
fi

# --------------------------------------------------------------------------- packages & services
if $full; then
    if ! $dry; then
        drain_stdin
        sudo -v || die "sudo failed"
        info "Install log: $LOG"
    fi

    step "System upgrade"
    run_pacman -Syu --needed --noconfirm base-devel git
    ok "System up to date"

    step "Core packages"
    extra=()
    [ "$opt_browser" = "firefox" ] && extra+=(firefox)
    $opt_ocr && extra+=(tesseract tesseract-data-eng)
    [ "$opt_dm" = "on" ] && extra+=(greetd greetd-tuigreet)

    mapfile -t repo_pkgs < <(list_pkgs "$REPO_DIR/packages.txt")
    mapfile -t missing < <(pacman -T "${repo_pkgs[@]}" "${extra[@]}" 2>/dev/null || true)
    if [ "${#missing[@]}" -gt 0 ]; then
        run_pacman -S --needed --noconfirm "${missing[@]}"
        ok "Installed ${#missing[@]} core package(s)"
    else
        ok "All ${#repo_pkgs[@]} core packages already installed"
    fi

    step "AUR packages"
    aur=""
    for helper in paru yay; do
        if has "$helper"; then
            aur="$helper"
            break
        fi
    done

    if [ -z "$aur" ]; then
        if $dry; then
            info "would bootstrap yay-bin from AUR"
            aur="yay"
        else
            tmp="$(mktemp -d)"
            git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" 2>&1 | tee -a "$LOG"
            (cd "$tmp/yay-bin" && makepkg -si --noconfirm) 2>&1 | tee -a "$LOG"
            rm -rf "$tmp"
            aur="yay"
        fi
    fi
    info "AUR helper: $aur"

    aur_extra=()
    [ "$opt_browser" = "zen" ] && aur_extra+=(zen-browser-bin)
    mapfile -t aur_pkgs < <(list_pkgs "$REPO_DIR/packages-aur.txt")
    mapfile -t missing_aur < <(pacman -T "${aur_pkgs[@]}" "${aur_extra[@]}" 2>/dev/null || true)
    if [ "${#missing_aur[@]}" -gt 0 ]; then
        if $dry; then
            printf '    %s[DRY]%s  $ %s -S --needed --noconfirm %s\n' \
                "$blue" "$reset" "$aur" "${missing_aur[*]}"
        else
            pacman_preflight
            drain_stdin
            "$aur" -S --needed --noconfirm "${missing_aur[@]}" 2>&1 | tee -a "$LOG"
            ok "Installed AUR package(s): ${missing_aur[*]}"
        fi
    else
        ok "All AUR packages already installed"
    fi

    step "Services and login screen"
    case "$opt_dm" in
        keep) skip "keeping $current_dm" ;;
        off) skip "no login screen (start Hyprland from TTY with start-hyprland)" ;;
        on)
            sbackup /etc/greetd/config.toml
            greetd_conf='[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --remember-session --asterisks --cmd start-hyprland"
user = "greeter"
'
            if $dry; then
                info "would write /etc/greetd/config.toml"
            else
                sudo mkdir -p /etc/greetd
                printf '%s' "$greetd_conf" | sudo tee /etc/greetd/config.toml >/dev/null
            fi
            run sudo systemctl enable -q greetd.service
            ok "greetd + tuigreet enabled"
            ;;
    esac

    if systemctl is-active -q iwd.service || systemctl is-active -q systemd-networkd.service; then
        run sudo systemctl enable -q NetworkManager.service
        warn "iwd or systemd-networkd is active: NetworkManager will start on reboot"
    else
        run sudo systemctl enable -q --now NetworkManager.service
        ok "NetworkManager"
    fi

    if $opt_hw; then
        run sudo systemctl enable -q --now bluetooth.service
        run sudo systemctl enable -q --now power-profiles-daemon.service
        ok "Bluetooth and power-profiles-daemon"
    else
        skip "Bluetooth and power-profiles-daemon"
    fi

    case "$opt_fish" in
        already) ok "login shell: fish" ;;
        on)
            run sudo chsh -s "$fish_bin" "$USER"
            ok "login shell: fish"
            ;;
        off) skip "login shell unchanged" ;;
    esac
fi

# --------------------------------------------------------------------------- configs & links
step "Dotfiles and links"

link_target() {
    local src="$1"
    local dst="$2"
    if [ ! -e "$src" ]; then
        warn "skip: $src (not in repo)"
        return 0
    fi
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        ok "$dst"
        return 0
    fi
    backup "$dst"
    run ln -s "$src" "$dst"
    ok "link: $dst -> $src"
}

# Keep ~/.config/fish as a real directory so fish_variables and fish_history stay per-user.
link_fish() {
    local src="$REPO_DIR/config/fish"
    local dst="$HOME/.config/fish"

    if [ -L "$dst" ]; then
        local old
        old="$(readlink "$dst")"
        if [ "$old" = "$src" ]; then
            info "fish: migrating ~/.config/fish from repo link to per-user directory"
            if $dry; then
                info "would replace symlink $dst with a real directory and link config.fish, conf.d, functions"
                return 0
            fi
            local mig="$HOME/.config/.fish-rei-mig.$$"
            mkdir -p "$mig"
            [ -f "$dst/fish_variables" ] && cp -a "$dst/fish_variables" "$mig/fish_variables"
            [ -f "$dst/fish_history" ] && cp -a "$dst/fish_history" "$mig/fish_history"
            rm "$dst"
            mv "$mig" "$dst"
        else
            backup "$dst"
        fi
    fi

    run mkdir -p "$dst"
    local item
    for item in config.fish conf.d functions; do
        if [ -e "$src/$item" ]; then
            link_target "$src/$item" "$dst/$item"
        fi
    done
}

run mkdir -p "$HOME/.config"
for dir in hypr kitty matugen yazi satty fd; do
    link_target "$REPO_DIR/config/$dir" "$HOME/.config/$dir"
done
link_fish

if [ "$(readlink "$HOME/.config/wlogout" 2>/dev/null || true)" = "$REPO_DIR/config/wlogout" ]; then
    run rm -f "$HOME/.config/wlogout"
fi
link_target "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"

if [ -L "$qs_dir" ]; then
    warn "$qs_dir links to $(readlink "$qs_dir")"
    ask "Move it aside (to ~/.config/quickshell.bak.$STAMP)?" || die "stopped: ~/.config/quickshell left untouched"
    backup "$qs_dir"
fi
run mkdir -p "$qs_dir"
link_target "$REPO_DIR/config/quickshell/rei" "$qs_dir/rei"

write_if_changed() {
    local path="$1"
    local content="$2"
    if [ -f "$path" ] && [ "$(cat "$path")" = "$content" ]; then
        ok "$path"
        return 0
    fi
    backup "$path"
    run mkdir -p "$(dirname "$path")"
    if $dry; then
        info "would write: $path"
    else
        printf '%s\n' "$content" > "$path"
        ok "write: $path"
    fi
}

gtk_css="/* rei: colors from matugen (~/.cache/rei/gtk.css), regenerated with the wallpaper. */
@import url(\"file://$HOME/.cache/rei/gtk.css\");"
write_if_changed "$HOME/.config/gtk-3.0/gtk.css" "$gtk_css"
write_if_changed "$HOME/.config/gtk-4.0/gtk.css" "$gtk_css"

qt_path="$HOME/.config/qt6ct/qt6ct.conf"
qt_conf="[Appearance]
color_scheme_path=$HOME/.cache/rei/qt6ct-colors.conf
custom_palette=true
icon_theme=Papirus-Dark
standard_dialogs=xdgdesktopportal
style=Fusion

[Fonts]
fixed=\"JetBrainsMono Nerd Font,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"
general=\"Noto Sans,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\""

if [ -f "$qt_path" ] && [ "$(grep -v '^icon_theme=' "$qt_path")" = "$(grep -v '^icon_theme=' <<<"$qt_conf")" ]; then
    ok "$qt_path"
else
    write_if_changed "$qt_path" "$qt_conf"
fi

write_stub() {
    local file="$HOME/.config/rei/$1"
    local content="$2"
    [ -f "$file" ] && return 0
    run mkdir -p "$HOME/.config/rei"
    run chmod 700 "$HOME/.config/rei"
    if $dry; then
        info "would create user override stub: $file"
    else
        printf '%s\n' "$content" > "$file"
        ok "stub: $file"
    fi
}

write_stub hyprland.lua '-- Your own Hyprland settings, loaded last (after windowrules.lua and autostart.lua).
-- rei updates never change this file. Examples:
-- hl.config({ general = { gaps_out = 10 } })
-- hl.bind("SUPER + G", hl.dsp.exec_cmd("gimp"))'

write_stub windowrules.lua '-- Your own window rules, loaded after rei'\''s (hypr/windowrules.lua). Examples:
-- hl.window_rule({ match = { class = "^(org.gnome.Calculator)$" }, float = true, center = true })
-- hl.window_rule({ match = { class = "^(steam)$" }, workspace = "5" })'

write_stub autostart.lua '-- Apps to start with Hyprland, after rei'\''s own (hypr/autostart.lua). Example:
-- hl.on("hyprland.start", function()
--     hl.exec_cmd("nextcloud --background")
-- end)'

btop_conf="$HOME/.config/btop/btop.conf"
if [ -L "$btop_conf" ]; then
    warn "btop.conf is a symlink ($(readlink "$btop_conf")): left untouched"
else
    if [ ! -e "$btop_conf" ]; then
        run mkdir -p "$(dirname "$btop_conf")"
        run cp "$REPO_DIR/config/btop/btop.conf" "$btop_conf"
    fi
    if [ -e "$btop_conf" ] && grep -qx 'color_theme = "rei"' "$btop_conf" && grep -qix 'theme_background = false' "$btop_conf"; then
        ok "btop: rei theme"
    else
        if [ -e "$btop_conf" ]; then
            if $dry; then
                info "would backup: $btop_conf -> $btop_conf.bak.$STAMP"
            else
                cp -a "$btop_conf" "$btop_conf.bak.$STAMP"
                BACKUPS+=("$btop_conf.bak.$STAMP")
            fi
        fi
        for kv in 'color_theme = "rei"' 'theme_background = false'; do
            key="${kv%% *}"
            if [ -e "$btop_conf" ] && grep -q "^${key}[[:space:]]*=" "$btop_conf" 2>/dev/null; then
                run sed -i "s|^${key}[[:space:]]*=.*|$kv|" "$btop_conf"
            elif $dry; then
                info "would append to $btop_conf: $kv"
            else
                printf '%s\n' "$kv" >> "$btop_conf"
            fi
        done
        ok "btop: rei theme configured"
    fi
fi

if has gsettings && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    # Sane defaults for pre-installed GTK apps (nemo, gnome-text-editor)
    gsettings set org.nemo.preferences show-location-entry true 2>/dev/null || true
    gsettings set org.nemo.preferences executable-text-activation 'display' 2>/dev/null || true
    gsettings set org.cinnamon.desktop.default-applications.terminal exec 'kitty' 2>/dev/null || true
    gsettings set org.gnome.TextEditor show-line-numbers true 2>/dev/null || true
    gsettings set org.gnome.TextEditor highlight-current-line true 2>/dev/null || true
    gsettings set org.gnome.TextEditor tab-width 4 2>/dev/null || true
    gsettings set org.gnome.TextEditor indent-style 'space' 2>/dev/null || true
    gsettings set org.gnome.TextEditor use-system-font false 2>/dev/null || true
    gsettings set org.gnome.TextEditor custom-font 'JetBrainsMono Nerd Font 11' 2>/dev/null || true
    gsettings set org.gnome.TextEditor restore-session false 2>/dev/null || true
fi

# --------------------------------------------------------------------------- theme & cache
step "Theme and cache"
run chmod +x \
    "$REPO_DIR"/config/quickshell/rei/scripts/*.sh \
    "$REPO_DIR"/config/matugen/wallpaper.sh \
    "$REPO_DIR"/config/hypr/scripts/*.sh \
    "$REPO_DIR"/scripts/*.sh \
    "$REPO_DIR"/update.sh

if has xdg-user-dirs-update; then
    spin "User directories" xdg-user-dirs-update
fi

run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
run chmod 700 "$HOME/.cache/rei" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
ok "rei state directories prepared (0700)"

if has matugen; then
    if [ -s "$HOME/.cache/rei/colors.json" ]; then
        ok "palette exists"
    else
        spin "Palette: default colors" "$REPO_DIR/config/matugen/wallpaper.sh" --palette
    fi
    $other_de && warn "another desktop is installed: GNOME and GTK apps share gsettings theme/icons/cursor"
    if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ] || [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
        if spin "GTK, Qt, icons and cursor" timeout 3 "$REPO_DIR/config/quickshell/rei/scripts/look.sh" apply; then
            :
        else
            warn "look.sh: some settings apply once inside a desktop session"
        fi
    else
        if spin "Qt, icons and cursor" timeout 3 "$REPO_DIR/config/quickshell/rei/scripts/look.sh" apply; then
            :
        else
            warn "look.sh: some settings apply once inside a desktop session"
        fi
    fi
else
    warn "matugen not installed: run ./install.sh without --links-only"
fi

# --------------------------------------------------------------------------- summary
CURRENT="summary"
pkg_ver() { pacman -Q "$1" 2>/dev/null | cut -d' ' -f2 || true; }
hypr_v="$(pkg_ver hyprland)"
qs_v="$(pkg_ver quickshell)"
browser_now="$(found_browser)"
if [ -z "$browser_now" ] && $dry && [ "$opt_browser" != "none" ]; then
    browser_now="$(browser_label) (after install)"
fi
case "${opt_dm:-}" in
    on) dm_now="greetd + tuigreet" ;;
    keep) dm_now="$current_dm (kept)" ;;
    *) dm_now="none (run start-hyprland on a TTY)" ;;
esac
$full || dm_now="$current_dm"
shell_now="$(getent passwd "$USER" | cut -d: -f7 || true)"
if [ "${opt_fish:-}" = "on" ] && $dry; then
    shell_now="$fish_bin (after install)"
fi

summary_line() { printf '  %s│%s %-12s %-47s %s│%s\n' "$dim" "$reset" "$1" "${2:0:47}" "$dim" "$reset"; }
summary_rule() { printf '  %s%s%s\n' "$dim" "$1" "$reset"; }

echo
summary_rule "╭──────────────────────────────────────────────────────────────╮"
summary_line "rei" "$($dry && echo "dry run: nothing changed" || echo "installed")"
summary_rule "├──────────────────────────────────────────────────────────────┤"
summary_line "Compositor" "Hyprland ${hypr_v:-not installed}"
summary_line "Shell" "Quickshell ${qs_v:-not installed}"
summary_line "Browser" "${browser_now:-none}"
summary_line "Login" "$dm_now"
summary_line "Login shell" "${shell_now:-unknown}"
if [ "${#BACKUPS[@]}" -gt 0 ]; then
    summary_line "Backups" "${#BACKUPS[@]} moved to *.bak.$STAMP"
    for b in "${BACKUPS[@]}"; do
        summary_line "" "${b/#$HOME/\~}"
    done
fi
[ "$LOG" != "/dev/null" ] && summary_line "Log" "${LOG/#$HOME/\~}"
summary_rule "├──────────────────────────────────────────────────────────────┤"
summary_line "Super+Return" "Terminal"
summary_line "Super+Space" "Apps and files"
summary_line "Super+A" "Control Center"
summary_line "Super+I" "Settings"
summary_line "Super+/" "Keybindings"
summary_line "Super+L" "Lock"
summary_rule "╰──────────────────────────────────────────────────────────────╯"
info "Wallpapers go in ~/Pictures/Wallpapers; pick one in Settings."

if $full && ! $dry; then
    if [ "$session" = "TTY" ]; then
        if ! $yes && ask "Reboot now?"; then
            sudo systemctl reboot
        fi
        info "Reboot when ready: sudo systemctl reboot"
    elif [ "${XDG_CURRENT_DESKTOP:-}" = "Hyprland" ]; then
        info "Already in Hyprland: run hyprctl reload and ~/.config/quickshell/rei/scripts/shell.sh"
    else
        info "Log out, then choose Hyprland at the login screen."
    fi
fi
