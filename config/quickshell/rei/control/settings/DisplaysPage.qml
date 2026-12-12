import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.bar

// Displays & Input: monitor info (hyprctl monitors -j) and input options (hyprland.lua).
Page {
    id: page
    title: "Displays & Input"
    property var monitors: []

    Process {
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector { onStreamFinished: page.monitors = JSON.parse(text || "[]") }
    }

    SectionLabel { text: "Displays" }
    Repeater {
        model: page.monitors
        Rectangle {
            id: mon
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 58
            radius: Theme.rNormal
            color: Theme.layer1
            ColumnLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 2
                BarText {
                    text: String.fromCodePoint(0xf0379) + "  " + mon.modelData.name + (mon.modelData.focused ? "  (focused)" : "")
                    font.bold: true
                }
                BarText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Theme.outline
                    font.pixelSize: 11
                    text: `${mon.modelData.width}x${mon.modelData.height} @ ${mon.modelData.refreshRate.toFixed(0)} Hz · scale ${mon.modelData.scale} · ${mon.modelData.description}`
                }
            }
        }
    }

    SectionLabel { text: "Touchpad & Keyboard" }
    Card {
        HyprOptions {
            Layout.fillWidth: true
            file: "hyprland.lua"
            options: [
                { key: "natural_scroll", path: "input.touchpad", label: "Natural scroll", type: "bool" },
                { key: "scroll_factor", path: "input.touchpad", label: "Scroll speed", min: 0.1, max: 2, step: 0.1 },
                { key: "repeat_rate", path: "input", label: "Key repeat rate", min: 10, max: 80, unit: "/s" },
                { key: "repeat_delay", path: "input", label: "Key repeat delay", min: 150, max: 800, step: 25, unit: " ms" }
            ]
        }
    }
}
