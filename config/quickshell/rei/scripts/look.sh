#!/usr/bin/env bash
# Desktop look outside the shell: light/dark for GTK and Qt apps, icon theme, cursor.
#   look.sh apply               re-apply everything (login, after a mode change)
#   look.sh cursor NAME [SIZE]  set the cursor theme (e.g. Bibata-Modern-Classic, Bibata-Modern-Ice)
#   look.sh icons FAMILY        set the icon theme family (Papirus, breeze, ...); the -Dark/-Light
#                               variant follows the mode
#   look.sh list-cursors | list-icons   installed choices, one per line
# State lives in ~/.cache/rei/{mode,cursor,cursor-size,icons}. The shell's own icon theme is
# passed as QS_ICON_THEME by shell.sh, which is restarted only when that variant changes.
set -u
cache="$HOME/.cache/rei"
mkdir -p "$cache"
here="$(dirname "$(readlink -f "$0")")"
dirs=("$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons)

get() { cat "$cache/$1" 2>/dev/null || echo "$2"; }
exists() { for d in "${dirs[@]}"; do [ -f "$d/$1/index.theme" ] && return 0; done; return 1; }
has_cursors() { for d in "${dirs[@]}"; do [ -d "$d/$1/cursors" ] && return 0; done; return 1; }

# Icon theme name for a family in the current mode: dark wants FAMILY-Dark, light FAMILY-Light,
# else the family itself.
variant() {
    local f="$1" m="$2" c
    if [ "$m" = dark ]; then set -- "$f-Dark" "$f-dark" "$f"; else set -- "$f-Light" "$f-light" "$f"; fi
    for c in "$@"; do exists "$c" && { echo "$c"; return; }; done
    echo "$f"
}

apply() {
    local mode cursor size family icons
    mode="$(get mode dark)" cursor="$(get cursor Bibata-Modern-Classic)" size="$(get cursor-size 24)"
    family="$(get icons Papirus)"
    icons="$(variant "$family" "$mode")"
    has_cursors "$cursor" || cursor=Adwaita

    if command -v gsettings >/dev/null && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ] || [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; }; then
        local g=org.gnome.desktop.interface
        timeout 3 gsettings set $g color-scheme "$([ "$mode" = dark ] && echo prefer-dark || echo prefer-light)"
        local gtk=adw-gtk3; [ "$mode" = dark ] && gtk=adw-gtk3-dark
        exists "$gtk" || [ -d "/usr/share/themes/$gtk" ] || gtk="$([ "$mode" = dark ] && echo Adwaita-dark || echo Adwaita)"
        # Switching away and back makes running GTK apps reload ~/.config/gtk-*/gtk.css.
        timeout 3 gsettings set $g gtk-theme "$gtk-reload-"
        timeout 3 gsettings set $g gtk-theme "$gtk"
        timeout 3 gsettings set $g icon-theme "$icons"
        timeout 3 gsettings set $g cursor-theme "$cursor"
        timeout 3 gsettings set $g cursor-size "$size"
    fi

    # Qt apps (qt6ct): icon theme follows the same variant.
    local qt="$HOME/.config/qt6ct/qt6ct.conf"
    [ -f "$qt" ] && sed -i "s/^icon_theme=.*/icon_theme=$icons/" "$qt"

    # Cursor for Hyprland, XWayland and apps that only read ~/.icons/default.
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl setcursor "$cursor" "$size" >/dev/null
    mkdir -p "$HOME/.icons/default"
    printf '[Icon Theme]\nInherits=%s\n' "$cursor" > "$HOME/.icons/default/index.theme"

    # Sync matugen primary color to ~/.config/kdeglobals so xdg-desktop-portal-kde
    # exposes org.freedesktop.appearance.accent-color (used by Materialgram, etc.).
    if [ -r "$cache/colors.json" ]; then
        local hex rgb
        hex="$(sed -n 's/.*"primary": "#\([0-9a-fA-F]\{6\}\)".*/\1/p' "$cache/colors.json" | head -n1)"
        if [ -n "$hex" ]; then
            rgb="$((16#${hex:0:2})),$((16#${hex:2:2})),$((16#${hex:4:2}))"
            local kde="$HOME/.config/kdeglobals" prev_accent="" prev_sel=""
            if [ -f "$kde" ]; then
                prev_accent="$(sed -n 's/^AccentColor=//p' "$kde" | head -n1)"
                prev_sel="$(sed -n '/^\[Colors:Selection\]/,/^\[/{s/^BackgroundNormal=//p}' "$kde" | head -n1)"
            fi
            if [ "$prev_accent" != "$rgb" ] || [ "$prev_sel" != "#$hex" ]; then
                if [ -f "$kde" ]; then
                    if grep -q '^AccentColor=' "$kde"; then
                        sed -i "s/^AccentColor=.*/AccentColor=$rgb/" "$kde"
                    elif grep -q '^\[General\]' "$kde"; then
                        sed -i "/^\[General\]/a AccentColor=$rgb" "$kde"
                    else
                        printf '\n[General]\nAccentColor=%s\n' "$rgb" >> "$kde"
                    fi
                    sed -i "s/^DecorationFocus=.*/DecorationFocus=#$hex/" "$kde"
                    if grep -q '^\[Colors:Selection\]' "$kde"; then
                        sed -i "/^\[Colors:Selection\]/,/^\[/{s/^BackgroundNormal=.*/BackgroundNormal=#$hex/; s/^BackgroundAlternate=.*/BackgroundAlternate=#$hex/}" "$kde"
                    else
                        printf '\n[Colors:Selection]\nBackgroundNormal=#%s\nBackgroundAlternate=#%s\n' "$hex" "$hex" >> "$kde"
                    fi
                else
                    printf '[General]\nAccentColor=%s\n\n[Colors:Selection]\nBackgroundNormal=#%s\nBackgroundAlternate=#%s\n' "$rgb" "$hex" "$hex" > "$kde"
                fi
                systemctl --user restart plasma-xdg-desktop-portal-kde.service >/dev/null 2>&1 || true
            fi
        fi
    fi

    # The shell: restart only if its icon variant changed.
    if [ -z "${REI_NO_RESTART:-}" ] && [ "$(get shell-icons "")" != "$icons" ]; then
        printf '%s\n' "$icons" > "$cache/shell-icons"
        pgrep -u "$USER" -f '^qs -c rei( -n)?$' >/dev/null && setsid -f "$here/shell.sh" --restart >/dev/null 2>&1
    fi
    return 0
}

case "${1:-}" in
    apply) apply ;;
    cursor)
        [ -n "${2:-}" ] && has_cursors "$2" || { echo "look.sh: no cursor theme '${2:-}'" >&2; exit 1; }
        printf '%s\n' "$2" > "$cache/cursor"
        [[ "${3:-}" =~ ^[0-9]+$ ]] && printf '%s\n' "$3" > "$cache/cursor-size"
        apply ;;
    icons)
        [ -n "${2:-}" ] && { exists "$2" || exists "$2-Dark" || exists "$2-dark"; } || { echo "look.sh: no icon theme '${2:-}'" >&2; exit 1; }
        printf '%s\n' "$2" > "$cache/icons"
        apply ;;
    list-cursors)
        for d in "${dirs[@]}"; do for t in "$d"/*/cursors; do [ -d "$t" ] && basename "$(dirname "$t")"; done; done | sort -u ;;
    list-icons)
        # Families: themes with icon directories (not cursor-only), -Dark/-Light folded into the family.
        for d in "${dirs[@]}"; do for t in "$d"/*/index.theme; do
            grep -q '^Directories=.' "$t" || continue
            n="$(basename "$(dirname "$t")")"
            case "$n" in default|hicolor|locolor|AdwaitaLegacy) continue ;; esac
            n="${n%-Dark}"; n="${n%-dark}"; n="${n%-Light}"; n="${n%-light}"
            exists "$n" || exists "$n-Dark" || exists "$n-dark" && echo "$n"
        done; done | sort -u ;;
    *) echo "usage: look.sh apply | cursor NAME [SIZE] | icons FAMILY | list-cursors | list-icons" >&2; exit 1 ;;
esac
