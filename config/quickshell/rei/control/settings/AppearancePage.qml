import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control

// Appearance & Theme: color mode, wallpaper grid, and live window look sliders (look.lua).
ColumnLayout {
    id: page
    property string mode: "dark"
    property string scheme: "scheme-content"
    property int sub: 0

    spacing: 14

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/mode"
        printErrors: false
        onLoaded: page.mode = text().trim() || "dark"
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/scheme"
        printErrors: false
        onLoaded: page.scheme = text().trim() || "scheme-content"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        BarText {
            Layout.fillWidth: true
            text: "Appearance & Theme"
            font.pixelSize: 18
            font.bold: true
        }
        Segmented {
            Layout.preferredWidth: 200
            current: page.sub
            options: [{ value: 0, label: "Wallpaper" }, { value: 1, label: "Windows" }]
            onSelected: v => page.sub = v
        }
        Segmented {
            Layout.preferredWidth: 180
            current: page.mode
            options: [{ value: "dark", label: "Dark", glyph: 0xf0594 }, { value: "light", label: "Light", glyph: 0xf05a8 }]
            onSelected: v => {
                page.mode = v;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.config/matugen/wallpaper.sh", "--mode", v]);
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        BarText { text: "Colors" }
        Segmented {
            Layout.fillWidth: true
            current: page.scheme
            options: [
                { value: "scheme-content", label: "Wallpaper" },
                { value: "scheme-fidelity", label: "Fidelity" },
                { value: "scheme-tonal-spot", label: "Tonal" },
                { value: "scheme-expressive", label: "Expressive" },
                { value: "scheme-monochrome", label: "Mono" }
            ]
            onSelected: v => {
                page.scheme = v;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.config/matugen/wallpaper.sh", "--scheme", v]);
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        sourceComponent: page.sub === 0 ? wallpapers : windows
    }

    Component { id: wallpapers; WallpaperTab {} }
    Component {
        id: windows
        Flickable {
            clip: true
            contentHeight: optsCard.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Card {
                id: optsCard
                width: parent.width - 8
            HyprOptions {
                id: opts
                Layout.fillWidth: true
                file: "look.lua"
                options: [
                    { key: "gaps_in", path: "general", label: "Inner gaps", max: 30, unit: " px" },
                    { key: "gaps_out", path: "general", label: "Outer gaps", max: 60, unit: " px" },
                    { key: "border_size", path: "general", label: "Border width", max: 10, unit: " px" },
                    { key: "rounding", path: "decoration", label: "Rounding", max: 30, unit: " px" },
                    { key: "active_opacity", path: "decoration", label: "Active opacity", min: 0.5, max: 1, step: 0.05 },
                    { key: "inactive_opacity", path: "decoration", label: "Inactive opacity", min: 0.5, max: 1, step: 0.05 },
                    // Caps match CLAUDE.md: blur size <= 6, passes <= 3.
                    { key: "size", path: "decoration.blur", label: "Blur size", min: 1, max: 6 },
                    { key: "passes", path: "decoration.blur", label: "Blur passes", min: 1, max: 3 }
                ]
            }
            }
        }
    }
}
