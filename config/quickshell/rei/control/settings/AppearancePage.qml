import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control

// Appearance & Theme: color mode and scheme, live window look sliders (look.lua), and
// icon theme / cursor for apps (scripts/look.sh).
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
            Layout.preferredWidth: 320
            current: page.sub
            options: [{ value: 0, label: "Windows" }, { value: 1, label: "Icons & bar" }]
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

    Rectangle {
        implicitWidth: pickText.implicitWidth + 32
        implicitHeight: 32
        radius: 16
        color: Theme.surface
        BarText { id: pickText; anchors.centerIn: parent; text: "Choose wallpaper"; font.bold: true }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openPicker() }
    }

    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        sourceComponent: [windows, look][page.sub]
    }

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

    Component {
        id: look
        Flickable {
            id: lookTab
            clip: true
            contentHeight: lookCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            readonly property string script: Quickshell.shellDir + "/scripts/look.sh"
            readonly property string cache: Quickshell.env("HOME") + "/.cache/rei/"
            property var cursors: []
            property var iconSets: []
            property string cursor: "Bibata-Modern-Classic"
            property string cursorSize: "24"
            property string icons: "Papirus"

            function run(args) { Quickshell.execDetached([script, ...args]); }

            Process {
                running: true
                command: [lookTab.script, "list-cursors"]
                stdout: StdioCollector { onStreamFinished: lookTab.cursors = text.split("\n").filter(Boolean) }
            }
            Process {
                running: true
                command: [lookTab.script, "list-icons"]
                stdout: StdioCollector { onStreamFinished: lookTab.iconSets = text.split("\n").filter(Boolean) }
            }
            FileView { path: lookTab.cache + "cursor"; printErrors: false; onLoaded: lookTab.cursor = text().trim() || lookTab.cursor }
            FileView { path: lookTab.cache + "cursor-size"; printErrors: false; onLoaded: lookTab.cursorSize = text().trim() || "24" }
            FileView { path: lookTab.cache + "icons"; printErrors: false; onLoaded: lookTab.icons = text().trim() || lookTab.icons }

            component Choice: Rectangle {
                id: ch
                property string label
                property bool selected
                signal picked()
                implicitWidth: Math.max(140, t.implicitWidth + 28)
                implicitHeight: 40
                radius: Theme.rSmall
                color: selected ? Theme.primaryContainer : m.containsMouse ? Theme.surface : Theme.layer1
                border.width: selected ? 1 : 0
                border.color: Theme.primary
                BarText {
                    id: t
                    anchors.centerIn: parent
                    text: ch.label
                    color: ch.selected ? Theme.fgOnPrimaryContainer : Theme.fg
                }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.picked() }
            }

            ColumnLayout {
                id: lookCol
                width: parent.width - 8
                spacing: 12

                Card {
                    Layout.fillWidth: true
                    SectionLabel { text: "Bar" }
                    RowLayout {
                        Layout.fillWidth: true
                        BarText { text: "Resources monitor"; Layout.fillWidth: true }
                        Switch { checked: Prefs.barResources; onToggled: Prefs.barResources = !checked }
                    }
                    RowLayout {
                        visible: Prefs.barResources
                        Layout.fillWidth: true
                        spacing: 8
                        BarText { text: "Show in the bar"; color: Theme.fgVariant; Layout.fillWidth: true }
                        Repeater {
                            model: [
                                { key: "barCpu", label: "CPU" },
                                { key: "barRam", label: "RAM" },
                                { key: "barSwap", label: "Swap" },
                                { key: "barDisk", label: "Disk" }
                            ]
                            Rectangle {
                                id: chip
                                required property var modelData
                                readonly property bool on: Prefs[modelData.key]
                                implicitWidth: chipText.implicitWidth + 26
                                implicitHeight: 30
                                radius: Theme.rSmall
                                color: on ? Theme.primaryContainer : Theme.surface
                                border.width: on ? 1 : 0
                                border.color: Theme.primary
                                BarText {
                                    id: chipText
                                    anchors.centerIn: parent
                                    text: chip.modelData.label
                                    color: chip.on ? Theme.fgOnPrimaryContainer : Theme.fg
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Prefs[chip.modelData.key] = !chip.on
                                }
                            }
                        }
                    }
                    BarText {
                        visible: Prefs.barResources
                        text: "The popup on hover always shows everything."
                        font.pixelSize: 11
                        color: Theme.outline
                    }
                    RowLayout {
                        visible: Prefs.barResources
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            BarText { text: "Live graphs" }
                            BarText {
                                text: "Graphs of the last two minutes in the bar and popup, instead of meters (about 5 MB more)."
                                font.pixelSize: 11
                                color: Theme.outline
                            }
                        }
                        Switch { checked: Prefs.resourceGraphs; onToggled: Prefs.resourceGraphs = !checked }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    SectionLabel { text: "Cursor" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: lookTab.cursors
                            Choice {
                                required property string modelData
                                label: modelData
                                selected: modelData === lookTab.cursor
                                onPicked: { lookTab.cursor = modelData; lookTab.run(["cursor", modelData, lookTab.cursorSize]); }
                            }
                        }
                    }
                    RowLayout {
                        spacing: 12
                        BarText { text: "Size" }
                        Segmented {
                            Layout.preferredWidth: 240
                            current: lookTab.cursorSize
                            options: [{ value: "20", label: "20" }, { value: "24", label: "24" }, { value: "32", label: "32" }, { value: "40", label: "40" }]
                            onSelected: v => { lookTab.cursorSize = v; lookTab.run(["cursor", lookTab.cursor, v]); }
                        }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    SectionLabel { text: "Icons" }
                    BarText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        font.pixelSize: 11
                        color: Theme.fgVariant
                        text: "Apps use the dark or light variant to match the color mode. The shell restarts when its icons change."
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: lookTab.iconSets
                            Choice {
                                required property string modelData
                                label: modelData
                                selected: modelData === lookTab.icons
                                onPicked: { lookTab.icons = modelData; lookTab.run(["icons", modelData]); }
                            }
                        }
                    }
                }
            }
        }
    }
}
