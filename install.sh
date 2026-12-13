#!/usr/bin/env bash
# Install rei on Arch Linux (or an Arch-based distro), from a bare TTY install to a ready desktop:
# packages (pacman + AUR), services, login screen, shell, config links, theme. Then reboot.
#
#   ./install.sh               everything (asks once before changing the system)
#   ./install.sh --links-only  only link the configs into ~/.config and prepare the theme cache
#   ./install.sh --dry-run     print what would run, change nothing
#   ./install.sh --yes         do not ask (still asks for the sudo password)
#   ./install.sh --no-dm       do not set up a login screen (start Hyprland yourself: start-hyprland)
#
# Safe to run again: packages use --needed, links that already point here are kept, and anything
# replaced in ~/.config or /etc is moved to <name>.bak.<timestamp>.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%s)"
full=true dry=false yes=false dm=true
for arg in "$@"; do
    case "$arg" in
        --links-only) full=false ;;
        --dry-run) dry=true ;;
        --yes|-y) yes=true ;;
        --no-dm) dm=false ;;
        -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "install.sh: unknown option $arg (see --help)" >&2; exit 1 ;;
    esac
done

bold=$'\e[1m' dim=$'\e[2m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[31m' reset=$'\e[0m'
step() { printf '\n%s==> %s%s\n' "$bold" "$*" "$reset"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    %s! %s%s\n' "$yellow" "$*" "$reset"; }
die() { printf '%serror: %s%s\n' "$red" "$*" "$reset" >&2; exit 1; }
# run CMD...: run it, or print it with --dry-run.
run() { if $dry; then printf '    %s$ %s%s\n' "$dim" "$*" "$reset"; else "$@"; fi; }
ask() { # ask "question" -> 0 for yes (default yes)
    $yes && return 0
    local a; read -r -p "    $1 [Y/n] " a; [[ -z "$a" || "$a" =~ ^[Yy] ]]
}
ask_no() { # ask_no "question" -> 0 for yes (default no, and no under --yes)
    $yes && return 1
    local a; read -r -p "    $1 [y/N] " a; [[ "$a" =~ ^[Yy] ]]
}
# Another desktop on this machine (GNOME, KDE, ...): rei must not change its shell or look unasked.
other_de=false
for s in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
    [ -e "$s" ] || continue
    case "$(basename "$s")" in hyprland*|Hyprland*) ;; *) other_de=true ;; esac
done
backup() { # backup PATH: move it aside if it exists
    if [ -e "$1" ] || [ -L "$1" ]; then run mv "$1" "$1.bak.$STAMP"; info "backup: $1 -> $1.bak.$STAMP"; fi
}
sbackup() { # backup a root-owned PATH
    $dry && { info "backup: $1 (if present)"; return; }
    if sudo test -e "$1"; then run sudo cp -a "$1" "$1.bak.$STAMP"; info "backup: $1 -> $1.bak.$STAMP"; fi
}
list() { sed -e 's/#.*//' -e '/^\s*$/d' "$1"; }

# --------------------------------------------------------------------------- checks
[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root (sudo is used when needed)"
if $full; then
    command -v pacman >/dev/null || die "rei installs packages with pacman (Arch or Arch-based). Elsewhere, install the packages in packages.txt yourself and run ./install.sh --links-only"
    command -v sudo >/dev/null || die "sudo is required: as root, pacman -S sudo and add yourself to the wheel group"
    printf '%srei installer%s\n' "$bold" "$reset"
    info "This installs ~$(list "$REPO_DIR/packages.txt" | wc -l) packages + $(list "$REPO_DIR/packages-aur.txt" | wc -l) from the AUR, enables"
    info "NetworkManager, Bluetooth and power profiles, $($dm && echo 'a login screen (greetd) if none is set up, ')offers fish as"
    info "your shell and links the configs. Existing configs are backed up."
    ask "Continue?" || exit 0
    $dry || sudo -v || die "sudo failed"
    # Keep sudo alive during long AUR builds.
    if ! $dry; then (while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done) 2>/dev/null & fi
fi

# --------------------------------------------------------------------------- packages
if $full; then
    step "System update and official packages"
    # A full upgrade first: installing on top of an outdated system is a partial upgrade.
    run sudo pacman -Syu --needed --noconfirm base-devel git
    # Only what is missing: pacman -T honours provides, so an installed -git variant counts.
    missing="$(pacman -T $(list "$REPO_DIR/packages.txt") || true)"
    # shellcheck disable=SC2086
    if [ -n "$missing" ]; then run sudo pacman -S --needed --noconfirm $missing; else info "all installed"; fi

    step "AUR packages"
    aur=""
    for h in paru yay; do command -v "$h" >/dev/null && { aur="$h"; break; }; done
    if [ -z "$aur" ]; then
        info "no AUR helper found: building yay-bin"
        tmp="$(mktemp -d)"
        run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
        if $dry; then info "(cd $tmp/yay-bin && makepkg -si --noconfirm)"; else (cd "$tmp/yay-bin" && makepkg -si --noconfirm); fi
        rm -rf "$tmp"
        aur=yay
    fi
    info "using $aur"
    missing="$(pacman -T $(list "$REPO_DIR/packages-aur.txt") || true)"
    # shellcheck disable=SC2086
    if [ -n "$missing" ]; then run "$aur" -S --needed --noconfirm $missing; else info "all installed"; fi

    step "Login screen"
    current="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"
    if ! $dm; then
        info "skipped (--no-dm): log in on a TTY and run start-hyprland"
    elif [ -n "$current" ]; then
        info "keeping your display manager ($(basename "$current" .service)); pick the Hyprland session there"
    else
        run sudo pacman -S --needed --noconfirm greetd greetd-tuigreet
        sbackup /etc/greetd/config.toml
        conf='[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --remember-session --asterisks --cmd start-hyprland"
user = "greeter"
'
        if $dry; then info "write /etc/greetd/config.toml (tuigreet, starts start-hyprland)"; else printf '%s' "$conf" | sudo tee /etc/greetd/config.toml >/dev/null; fi
        run sudo systemctl enable greetd.service
        info "greetd + tuigreet will show on boot"
    fi

    step "Services"
    # archinstall may have set up iwd or systemd-networkd: starting NetworkManager now would fight
    # them for the Wi-Fi card and could drop the connection mid-install. Then it starts at boot.
    if systemctl is-active -q iwd.service || systemctl is-active -q systemd-networkd.service; then
        run sudo systemctl enable NetworkManager.service
        warn "iwd or systemd-networkd is running: NetworkManager starts after the reboot."
        warn "Disable the old one then: sudo systemctl disable --now iwd systemd-networkd"
    else
        run sudo systemctl enable --now NetworkManager.service
    fi
    run sudo systemctl enable --now bluetooth.service
    run sudo systemctl enable --now power-profiles-daemon.service
    # PipeWire and WirePlumber are socket/user units, enabled by their packages.

    step "Shell"
    fish="$(command -v fish || echo /usr/bin/fish)"
    if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$fish" ]; then
        # Default no: the login shell is used by every desktop and TTY, not only rei. kitty runs fish anyway.
        $other_de && warn "another desktop is installed: your login shell is shared with it"
        if ask_no "Make fish your login shell?"; then run sudo chsh -s "$fish" "$USER"; info "login shell: fish"
        else info "login shell unchanged (kitty still opens fish)"; fi
    else
        info "fish is already your shell"
    fi
fi

# --------------------------------------------------------------------------- configs
step "Configs"
link() { # link <repo source> <target>
    local src="$1" dst="$2"
    [ -e "$src" ] || { warn "skip: $src (not in repo)"; return; }
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then info "ok:   $dst"; return; fi
    backup "$dst"
    run ln -s "$src" "$dst"
    info "link: $dst -> $src"
}
run mkdir -p "$HOME/.config"
for dir in hypr kitty fish matugen wlogout; do link "$REPO_DIR/config/$dir" "$HOME/.config/$dir"; done
link "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"
# ~/.config/quickshell may itself be a symlink into another dotfiles repo: replace it with a real dir.
if [ -L "$HOME/.config/quickshell" ]; then
    warn "~/.config/quickshell links to $(readlink "$HOME/.config/quickshell"): another shell setup will stop loading"
    ask "Move it aside (to ~/.config/quickshell.bak.$STAMP)?" || die "stopped: ~/.config/quickshell left as it is"
    backup "$HOME/.config/quickshell"
fi
run mkdir -p "$HOME/.config/quickshell"
link "$REPO_DIR/config/quickshell/rei" "$HOME/.config/quickshell/rei"

# GTK 3/4 and Qt read their colors from the matugen output in ~/.cache/rei (see look.sh).
write() { # write PATH CONTENT: replace PATH (backed up) unless it already has CONTENT
    if [ -f "$1" ] && [ "$(cat "$1")" = "$2" ]; then info "ok:   $1"; return; fi
    backup "$1"
    run mkdir -p "$(dirname "$1")"
    if $dry; then info "write $1"; else printf '%s\n' "$2" > "$1"; info "write: $1"; fi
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
    info "ok:   $qt"
else
    write "$qt" "$qtconf"
fi
# Per-user overrides (like end-4's custom/): updates to the repo never touch ~/.config/rei/.
custom="$HOME/.config/rei/hyprland.lua"
if [ ! -f "$custom" ]; then
    run mkdir -p "$(dirname "$custom")"
    if $dry; then info "write $custom"; else cat > "$custom" <<'LUA'
-- Your own Hyprland settings, loaded after rei's defaults (hypr/hyprland.lua).
-- rei updates never change this file. Examples:
-- hl.config({ general = { gaps_out = 10 } })
-- hl.bind("SUPER + G", hl.dsp.exec_cmd("gimp"))
LUA
    info "write: $custom"; fi
fi
# btop: transparent background, so it takes the terminal's (wallpaper) colors.
btop="$HOME/.config/btop/btop.conf"
if grep -q '^theme_background' "$btop" 2>/dev/null; then
    run sed -i 's/^theme_background.*/theme_background = False/' "$btop"
else
    run mkdir -p "$(dirname "$btop")"
    if $dry; then info "write $btop"; else echo 'theme_background = False' >> "$btop"; fi
fi
info "btop: theme_background = False"

# --------------------------------------------------------------------------- first boot
step "Theme"
run chmod +x "$REPO_DIR"/config/quickshell/rei/scripts/*.sh "$REPO_DIR"/config/matugen/wallpaper.sh \
    "$REPO_DIR"/config/hypr/scripts/*.sh "$REPO_DIR"/config/wlogout/menu.sh "$REPO_DIR"/scripts/*.sh
command -v xdg-user-dirs-update >/dev/null && run xdg-user-dirs-update
run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
# Private on a shared machine: clipboard previews, screen time, avatar, settings.
run chmod 700 "$HOME/.cache/rei" "$HOME/.cache/rei/clip" "$HOME/.config/rei" "$HOME/.local/share/rei"
if command -v matugen >/dev/null; then
    [ -s "$HOME/.cache/rei/colors.json" ] || { run "$REPO_DIR/config/matugen/wallpaper.sh" --palette && info "palette: generated default colors"; }
    # look.sh sets GTK theme, icons and cursor through gsettings, which GNOME itself also uses.
    $other_de && warn "another desktop is installed: GNOME and GTK apps there take rei's theme, icons and cursor"
    run "$REPO_DIR/config/quickshell/rei/scripts/look.sh" apply || warn "look.sh: some settings need the desktop session; they apply at login"
else
    warn "matugen is not installed: run ./install.sh (without --links-only) or install packages.txt"
fi

step "Done"
printf '    %srei is installed.%s Put wallpapers in ~/Pictures/Wallpapers and pick one in Settings (Super + I).\n' "$green" "$reset"
info "Keys: Super + / shows every shortcut."
if $full && ! $dry && [ -z "${WAYLAND_DISPLAY:-}" ]; then
    ask "Reboot now?" && sudo systemctl reboot
fi
