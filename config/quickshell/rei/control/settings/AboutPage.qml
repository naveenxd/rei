import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar

// About: system information, gathered once when the page opens.
Page {
    id: page
    title: "About"
    property var rows: []

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: page.rows = text.split("\n").filter(Boolean).map(l => l.split("\t"))
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 16
        DistroGlyph {}
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            BarText {
                text: page.rows.find(r => r[0] === "OS")?.[1] ?? ""
                font.pixelSize: 16
                font.bold: true
            }
            BarText {
                text: "rei · Hyprland + Quickshell"
                color: Theme.fgVariant
            }
        }
        Rectangle {
            implicitWidth: copyText.implicitWidth + 28
            implicitHeight: 34
            radius: 17
            color: copied.running ? Theme.primaryContainer : Theme.primary
            BarText {
                id: copyText
                anchors.centerIn: parent
                text: copied.running ? "Copied" : String.fromCodePoint(0xf018f) + "  Copy system info" // md-content_copy
                color: copied.running ? Theme.fgOnPrimaryContainer : Theme.fgOnPrimary
                font.bold: true
            }
            Timer { id: copied; interval: 1500 }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Quickshell.execDetached(["wl-copy", page.rows.map(r => r[0] + ": " + r[1]).join("\n")]);
                    copied.restart();
                }
            }
        }
    }

    Card {
        Repeater {
            model: page.rows
            RowLayout {
                id: info
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 16
                BarText {
                    text: info.modelData[0]
                    color: Theme.fgVariant
                    Layout.preferredWidth: 120
                }
                BarText {
                    Layout.fillWidth: true
                    text: info.modelData[1]
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
