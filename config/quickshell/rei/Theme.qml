pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Reactive color tokens from ~/.cache/rei/colors.json (written by matugen).
// "on*" names are reserved for signal handlers in QML, so on_surface is `fg`, on_primary is `fgOnPrimary`.
// Defaults are Catppuccin Mocha, used until the first matugen run.
Singleton {
    readonly property color bg: json.bg
    readonly property color surface: json.surface
    readonly property color surfaceAlt: json.surfaceAlt
    readonly property color primary: json.primary
    readonly property color fgOnPrimary: json.fgOnPrimary
    readonly property color fg: json.fg
    readonly property color outline: json.outline
    // Translucent panel color; Hyprland blurs behind rei-* layers (windowrules.lua).
    readonly property color glass: Qt.alpha(bg, 0.72)

    readonly property string font: "JetBrains Mono Nerd Font"
    readonly property int fontSize: 12
    readonly property int barHeight: 34
    readonly property int pillHeight: 26
    readonly property int anim: 180

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/colors.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        JsonAdapter {
            id: json
            property string bg: "#1e1e2e"
            property string surface: "#313244"
            property string surfaceAlt: "#45475a"
            property string primary: "#cba6f7"
            property string fgOnPrimary: "#11111b"
            property string fg: "#cdd6f4"
            property string outline: "#6c7086"
        }
    }
}
