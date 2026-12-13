import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.services

// Displays & Input: monitors (hyprctl monitors -j) with their scale, and input options (hyprland.lua).
Page {
    id: page
    title: "Displays & Input"
    property var monitors: []
    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
    property var layouts: ({}) // xkb layout codes, to refuse a typo before it reaches Hyprland

    // Applies now and saves it in ~/.config/rei/settings.lua (["monitor.NAME"] = scale, applied by
    // hypr/hyprland.lua at login, before your own hyprland.lua, whose monitor lines win). Hyprland
    // rounds a scale the resolution cannot divide evenly to the nearest one that fits.
    function setScale(m, s) {
        Quickshell.execDetached(["hyprctl", "eval", `hl.monitor({ output = "${m.name}", mode = "preferred", position = "auto", scale = ${s} })`]);
        HyprConfig.saveUser("monitor", "", m.name, s, "");
        refresh.start();
    }
    Timer { id: refresh; interval: 400; onTriggered: monitorsProc.running = true }

    FileView {
        path: "/usr/share/X11/xkb/rules/evdev.lst"
        printErrors: false
        onLoaded: {
            const section = text().split("! layout")[1]?.split("\n!")[0] ?? "";
            const set = {};
            for (const line of section.split("\n")) { // no String.matchAll in QML's JS
                const m = line.match(/^\s+(\S+)\s/);
                if (m) set[m[1]] = true;
            }
            page.layouts = set;
        }
    }

    Process {
        id: monitorsProc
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
            implicitHeight: 100
            radius: Theme.rNormal
            color: Theme.layer1
            ColumnLayout {
                anchors { fill: parent; margins: 14; leftMargin: 16; rightMargin: 16 }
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
                    text: `${mon.modelData.width}x${mon.modelData.height} @ ${mon.modelData.refreshRate.toFixed(0)} Hz · ${mon.modelData.description}`
                }
                RowLayout {
                    Layout.topMargin: 8
                    spacing: 6
                    BarText { text: "Scale"; Layout.preferredWidth: 60; color: Theme.fgVariant; font.pixelSize: 11 }
                    Repeater {
                        model: page.scales
                        Rectangle {
                            id: chip
                            required property real modelData
                            readonly property bool on: Math.abs(mon.modelData.scale - modelData) < 0.01
                            implicitWidth: 52
                            implicitHeight: 26
                            radius: 13
                            color: on ? Theme.primary : chipArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                            BarText { anchors.centerIn: parent; text: chip.modelData + "×"; font.pixelSize: 11; font.bold: chip.on; color: chip.on ? Theme.fgOnPrimary : Theme.fg }
                            MouseArea {
                                id: chipArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (!chip.on) page.setScale(mon.modelData, chip.modelData)
                            }
                        }
                    }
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
                { key: "repeat_delay", path: "input", label: "Key repeat delay", min: 150, max: 800, step: 25, unit: " ms" },
                // "us" or a list ("us,de"; switch with the layout keys). Enter applies.
                { key: "kb_layout", path: "input", label: "Keyboard layout", type: "text",
                  valid: v => /^[a-z_]+(,[a-z_]+)*$/.test(v) && v.split(",").every(l => page.layouts[l] || !Object.keys(page.layouts).length) }
            ]
        }
    }
}
