pragma Singleton
import QtQuick
import Quickshell

// Phosphor icons (assets/fonts, MIT): outline (Phosphor) and filled (Phosphor-Fill) share codepoints.
// Only the icons in use are mapped: add a name from phosphoricons.com with its codepoint from the
// font's style.css. Use through bar/Symbol.qml.
Singleton {
    readonly property string family: regular.name
    readonly property string fillFamily: filled.name
    readonly property var codepoints: ({
        "gear-six": 0xe272,
        "lock": 0xe2fa,
        "power": 0xe3da,
        "arrows-clockwise": 0xe094,
        "wifi-high": 0xe4ea,
        "wifi-medium": 0xe4ee,
        "wifi-low": 0xe4ec,
        "wifi-none": 0xe4f0,
        "wifi-slash": 0xe4f2,
        "bluetooth": 0xe0da,
        "bluetooth-connected": 0xe0dc,
        "bluetooth-slash": 0xe0de,
        "shield-check": 0xe40c,
        "shield": 0xe40a,
        "coffee": 0xe1c2,
        "moon": 0xe330,
        "bell": 0xe0ce,
        "bell-slash": 0xe0d4,
        "caret-right": 0xe13a,
        "leaf": 0xe2da,
        "scales": 0xe750,
        "gauge": 0xe628,
        "speaker-high": 0xe44a,
        "speaker-low": 0xe44c,
        "speaker-none": 0xe44e,
        "speaker-slash": 0xe45a,
        "sun": 0xe472,
        "skip-back": 0xe5a4,
        "skip-forward": 0xe5a6,
        "play-circle": 0xe3d2,
        "pause-circle": 0xe3a0,
        "user": 0xe4c2,
        "camera": 0xe10e,
        "check": 0xe182,
        "pencil-simple": 0xe3b4,
        "image": 0xe2ca
    })
    function glyph(name: string): string {
        const cp = codepoints[name];
        return cp ? String.fromCodePoint(cp) : "";
    }

    FontLoader { id: regular; source: Qt.resolvedUrl("assets/fonts/Phosphor.ttf") }
    FontLoader { id: filled; source: Qt.resolvedUrl("assets/fonts/Phosphor-Fill.ttf") }
}
