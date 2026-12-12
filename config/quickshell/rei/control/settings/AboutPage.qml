import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control

// About: hero card and a tile grid of system information, gathered once when the page opens.
Flickable {
    id: page
    property var info: ({})
    readonly property var copyRows: Object.entries(info).filter(([k]) => !k.endsWith("%"))

    clip: true
    contentHeight: col.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                for (const l of text.split("\n").filter(Boolean)) { const [k, v] = l.split("\t"); o[k] = v; }
                page.info = o;
            }
        }
    }

    // Info tile: icon, label, value, optional usage bar.
    component InfoTile: Rectangle {
        id: t
        property int glyph
        property string label
        property string value
        property real usage: -1
        Layout.fillWidth: true
        Layout.preferredHeight: 96
        radius: Theme.rNormal
        color: Theme.layer1
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 4
            RowLayout {
                spacing: 8
                BarText { text: String.fromCodePoint(t.glyph); font.pixelSize: 16; color: Theme.primary }
                BarText { text: t.label; color: Theme.fgVariant; font.pixelSize: 11 }
            }
            BarText {
                Layout.fillWidth: true
                text: t.value || "–"
                font.bold: true
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Item { Layout.fillHeight: true }
            Rectangle {
                visible: t.usage >= 0
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Theme.surfaceAlt
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, t.usage))
                    height: parent.height
                    radius: 3
                    color: t.usage > 0.85 ? Theme.error : Theme.primary
                }
            }
        }
    }

    ColumnLayout {
        id: col
        width: page.width - 8
        spacing: 12

        BarText {
            text: "About"
            font.pixelSize: 18
            font.bold: true
        }

        // Profile: picture and name, shown in the panel and on the lock screen
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 96
            radius: Theme.rLarge
            color: Theme.layer1
            Process {
                id: pick
                command: [Quickshell.shellDir + "/scripts/avatar-set.sh"]
                stdout: StdioCollector { onStreamFinished: if (text.trim() === "ok") Prefs.avatarVersion++ }
                stderr: StdioCollector { onStreamFinished: pickError.text = text.trim() }
            }
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 16
                Avatar {
                    size: 64
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { pickError.text = ""; pick.running = true; }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    BarText { text: "Name"; color: Theme.fgVariant; font.pixelSize: 11 }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Theme.rSmall
                        color: Theme.surface
                        border.width: nameInput.activeFocus ? 1 : 0
                        border.color: Theme.primary
                        TextInput {
                            id: nameInput
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            text: Prefs.displayName
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 13
                            maximumLength: 40
                            clip: true
                            onEditingFinished: Prefs.displayName = text.trim()
                            BarText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !nameInput.text && !nameInput.activeFocus
                                text: Quickshell.env("USER")
                                color: Theme.outline
                            }
                        }
                    }
                    BarText {
                        id: pickError
                        visible: text !== ""
                        color: Theme.error
                        font.pixelSize: 11
                    }
                }
                Rectangle {
                    implicitWidth: picText.implicitWidth + 28
                    implicitHeight: 36
                    radius: 18
                    color: picArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                    BarText { id: picText; anchors.centerIn: parent; text: pick.running ? "Choosing…" : "Change picture" }
                    MouseArea {
                        id: picArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!pick.running) { pickError.text = ""; pick.running = true; }
                    }
                }
            }
        }

        // Hero
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 120
            radius: Theme.rLarge
            color: Theme.primaryContainer
            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 18
                DistroGlyph { color: Theme.primary; ink: Theme.fgOnPrimary }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    BarText {
                        text: page.info.OS ?? ""
                        font.pixelSize: 20
                        font.bold: true
                        color: Theme.fgOnPrimaryContainer
                    }
                    BarText {
                        text: (page.info.User ?? "") + "@" + (page.info.Host ?? "") + "  ·  up " + (page.info.Uptime ?? "")
                        color: Theme.fgOnPrimaryContainer
                        opacity: 0.8
                    }
                    BarText {
                        text: "Hyprland " + (page.info.Hyprland ?? "") + "  ·  Quickshell " + (page.info.Quickshell ?? "")
                        font.pixelSize: 11
                        color: Theme.fgOnPrimaryContainer
                        opacity: 0.7
                    }
                }
                Rectangle {
                    implicitWidth: copyText.implicitWidth + 28
                    implicitHeight: 36
                    radius: 18
                    color: Theme.primary
                    BarText {
                        id: copyText
                        anchors.centerIn: parent
                        text: copied.running ? "Copied" : String.fromCodePoint(0xf018f) + "  Copy" // md-content_copy
                        color: Theme.fgOnPrimary
                        font.bold: true
                    }
                    Timer { id: copied; interval: 1500 }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["wl-copy", page.copyRows.map(([k, v]) => k + ": " + v).join("\n")]);
                            copied.restart();
                        }
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 10
            columnSpacing: 10

            InfoTile { glyph: 0xf0ee0; label: "CPU"; value: page.info.CPU ?? ""; Layout.columnSpan: 2 }      // md-cpu_64_bit
            InfoTile { glyph: 0xf0e7f; label: "Kernel"; value: page.info.Kernel ?? "" }                     // md-penguin
            InfoTile { glyph: 0xf08ae; label: "GPU"; value: page.info.GPU ?? ""; Layout.columnSpan: 3 }     // md-expansion_card
            InfoTile { glyph: 0xf035b; label: "Memory"; value: page.info.Memory ?? ""; usage: Number(page.info["Memory%"] ?? -1) }
            InfoTile {
                visible: page.info.Zram !== undefined
                glyph: 0xf035b; label: "Zram"; value: page.info.Zram ?? ""; usage: Number(page.info["Zram%"] ?? -1)
            }
            InfoTile { glyph: 0xf02ca; label: "Disk (/)"; value: page.info.Disk ?? ""; usage: Number(page.info["Disk%"] ?? -1) } // md-harddisk
            InfoTile { glyph: 0xf0954; label: "Uptime"; value: page.info.Uptime ?? "" }                      // md-timer_outline
            InfoTile { glyph: 0xf06bc; label: "Shell memory"; value: page.info["Shell memory"] ?? "" }
            InfoTile { glyph: 0xf05b0; label: "Hyprland"; value: page.info.Hyprland ?? "" }                   // md-window_maximize
        }
    }
}
