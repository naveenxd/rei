pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Reactive color tokens from ~/.cache/rei/colors.json (written by matugen).
// "on*" names are reserved for signal handlers in QML, so on_surface is `fg`, on_primary is `fgOnPrimary`.
// Defaults are Catppuccin Mocha, used until the first matugen run.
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

    // Rounding scale from end-4 (Appearance.rounding); windows use 18 (look.lua).
    readonly property int rSmall: 12
    readonly property int rNormal: 17
    readonly property int rLarge: 23

    readonly property string font: "JetBrains Mono Nerd Font"
    readonly property int fontSize: 12
    readonly property int barHeight: 40
    readonly property int pillHeight: 30
    readonly property int anim: 110

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/colors.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        JsonAdapter {
            id: json
            property string barBg: "#11111b"
            property string bg: "#1e1e2e"
            property string layer1: "#181825"
            property string surface: "#313244"
            property string surfaceAlt: "#45475a"
            property string primary: "#cba6f7"
            property string fgOnPrimary: "#11111b"
            property string fg: "#cdd6f4"
            property string outline: "#6c7086"
            property string outlineVariant: "#45475a"
            property string fgVariant: "#bac2de"
            property string primaryContainer: "#45385a"
            property string fgOnPrimaryContainer: "#e8dcff"
            property string error: "#f38ba8"
            property string secondary: "#b4befe"
            property string tertiary: "#94e2d5"
        }
    }
}
