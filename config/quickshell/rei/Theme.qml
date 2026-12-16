pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Reactive color tokens from ~/.cache/rei/colors.json (written by matugen).
// "on*" names are reserved for signal handlers in QML, so on_surface is `fg`, on_primary is `fgOnPrimary`.
// Defaults are neutral greys, used until the first matugen run.
Singleton {
    // Layers, darkest first (end-4 style): bar/OSD, panels, cards, controls.
    readonly property color barBg: json.barBg
    readonly property color bg: json.bg
    readonly property color layer1: json.layer1
    readonly property color surface: json.surface
    readonly property color surfaceAlt: json.surfaceAlt
    readonly property color primary: json.primary
    readonly property color fgOnPrimary: json.fgOnPrimary
    readonly property color fg: json.fg
    readonly property color outline: json.outline
    readonly property color outlineVariant: json.outlineVariant
    readonly property color fgVariant: json.fgVariant
    readonly property color primaryContainer: json.primaryContainer
    readonly property color fgOnPrimaryContainer: json.fgOnPrimaryContainer
    readonly property color error: json.error
    readonly property color secondary: json.secondary
    readonly property color tertiary: json.tertiary

    readonly property int rSmall: 12
    readonly property int rNormal: 20
    readonly property int rLarge: 28
    readonly property color hairline: Qt.alpha(outline, 0.22)
    readonly property color lifted: Qt.tint(layer1, Qt.alpha(primary, 0.045))

    readonly property string font: Qt.fontFamilies().includes("Google Sans Flex") ? "Google Sans Flex" : "Noto Sans"
    readonly property string mono: "JetBrains Mono Nerd Font"
    readonly property string symbols: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSize: 14
    readonly property int barHeight: 46
    readonly property int pillHeight: 34
    readonly property int anim: 165
    readonly property int settle: 280

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/colors.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        JsonAdapter {
            id: json
            property string barBg: "#000000"
            property string bg: "#0a0a0a"
            property string layer1: "#141414"
            property string surface: "#1f1f1f"
            property string surfaceAlt: "#2e2e2e"
            property string primary: "#ffffff"
            property string fgOnPrimary: "#000000"
            property string fg: "#ededed"
            property string outline: "#7a7a7a"
            property string outlineVariant: "#2a2a2a"
            property string fgVariant: "#b8b8b8"
            property string primaryContainer: "#333333"
            property string fgOnPrimaryContainer: "#ffffff"
            property string error: "#ff6b6b"
            property string secondary: "#c8c8c8"
            property string tertiary: "#a8a8a8"
        }
    }
}
