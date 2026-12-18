pragma Singleton
import QtQuick
import Quickshell

// Tabler icons (assets/fonts, MIT): outline (tabler-icons) and filled (tabler-icons-filled, fewer
// icons, own codepoints). Only names in use are mapped: [outline, filled or 0], codepoints from
// @tabler/icons-webfont's tabler-icons.css / tabler-icons-filled.css. Use through bar/Symbol.qml.
Singleton {
    readonly property string family: outline.name
    readonly property string filledFamily: filled.name
    readonly property var codepoints: ({
        "settings": [0xeb20, 0xf69e],
        "lock": [0xeae2, 0xfe15],
        "power": [0xeb0d, 0x0],
        "logout": [0xeba8, 0x0],
        "zzz": [0xf228, 0x0],
        "rotate-clockwise": [0xeb15, 0x0],
        "git-branch": [0xeab2, 0x0],
        "folder": [0xeaad, 0xf749],
        "eye": [0xea9a, 0xf679],
        "eye-off": [0xecf0, 0x0],
        "calculator": [0xeb80, 0xfb26],
        "copy": [0xea7a, 0x101e2],
        "pencil": [0xeb04, 0x101cf],
        "alert-circle": [0xea05, 0xf6ee],
        "clear-all": [0xee41, 0x0],
        "bell-z": [0xeff1, 0xf727],
        "send": [0xeb1e, 0x101ca],
        "refresh": [0xeb13, 0x0],
        "check": [0xea5e, 0x101e6],
        "x": [0xeb55, 0x101c6],
        "terminal-2": [0xebef, 0x0],
        "download": [0xea96, 0x101dc],
        "wifi": [0xeb52, 0x0],
        "wifi-1": [0xeba4, 0x0],
        "wifi-2": [0xeba5, 0x0],
        "wifi-0": [0xeba3, 0x0],
        "wifi-off": [0xecfa, 0x0],
        "bluetooth": [0xea37, 0x0],
        "bluetooth-connected": [0xecea, 0x0],
        "bluetooth-off": [0xeceb, 0x0],
        "brand-cloudflare": [0xfa4e, 0x0],
        "mug": [0xeafb, 0x10009],
        "moon": [0xeaf8, 0xf684],
        "bell": [0xea35, 0xf669],
        "bell-off": [0xece9, 0x0],
        "chevron-right": [0xea61, 0x101e4],
        "leaf": [0xed4f, 0x101c2],
        "scale": [0xebc2, 0x101cd],
        "gauge": [0xeab1, 0xfc2c],
        "volume": [0xeb51, 0x0],
        "volume-2": [0xeb4f, 0x0],
        "volume-3": [0xeb50, 0x0],
        "volume-off": [0xf1c3, 0x0],
        "sun": [0xeb30, 0xf6a9],
        "player-skip-back": [0xed48, 0xf693],
        "player-skip-forward": [0xed49, 0xf694],
        "player-play": [0xed46, 0xf691],
        "player-pause": [0xed45, 0xf690],
        "music": [0xeafc, 0x0],
        "disc": [0xea90, 0x0],
        "microphone": [0xeaf0, 0xfe0f],
        "microphone-off": [0xed16, 0x0],
        "keyboard": [0xebd6, 0x100a2],
        "brightness-up": [0xeb7e, 0xfb24],
        "shield-lock": [0xed58, 0xf763],
        "user": [0xeb4d, 0xfd19],
        "photo": [0xeb0a, 0xfa4a],
        "clipboard": [0xea6f, 0x100cc],
        "cpu": [0xef8e, 0x0],
        "memory": [0x102b7, 0x0],
        "arrows-exchange": [0xf1f4, 0x0],
        "database": [0xea88, 0x101e1],
        "device-desktop": [0xea89, 0x1004a],
        "menu-2": [0xec42, 0x0],
        "player-stop": [0xed4a, 0x0],
        "plug": [0xebd9, 0x0],
        "battery": [0xea34, 0x0],
        "battery-1": [0xea2f, 0x0],
        "battery-2": [0xea30, 0x0],
        "battery-3": [0xea31, 0x0],
        "battery-4": [0xea32, 0x0],
        "battery-charging": [0xea33, 0x0],
        "info-circle": [0xeac5, 0x0],
        "stack-2": [0xeef7, 0x0],
        "lock": [0xeae2, 0x0],
        "trash": [0xeb41, 0x0],
        "dots-vertical": [0xea94, 0x0],
        "bolt": [0xea38, 0x0],
        "arrow-big-up": [0xeddd, 0x0],
        "arrow-big-up-line": [0xefee, 0x0],
        "arrow-big-up-lines": [0xefef, 0x0]
    })
    function hasFilled(name: string): bool { return (codepoints[name]?.[1] ?? 0) > 0; }
    function glyph(name: string, fill: bool): string {
        const cp = codepoints[name];
        if (!cp) return "";
        return String.fromCodePoint(fill && cp[1] ? cp[1] : cp[0]);
    }

    FontLoader { id: outline; source: Qt.resolvedUrl("assets/fonts/tabler-icons.ttf") }
    FontLoader { id: filled; source: Qt.resolvedUrl("assets/fonts/tabler-icons-filled.ttf") }
}
