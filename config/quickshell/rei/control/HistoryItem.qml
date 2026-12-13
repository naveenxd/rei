import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.bar
import qs.notifs

// One Control Center notification. The first of an app's group carries the app header (icon,
// name, count, clear the app's notifications). Actions show while the app keeps it open.
ColumnLayout {
    id: item
    required property var modelData // history entry + { first, groupSize }
    property real now: Date.now()
    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
    readonly property var actions: Array.from(modelData.n?.actions ?? []).filter(a => a.identifier !== "default")

    function ago(t) {
        const s = (now - t.getTime()) / 1000;
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + "m";
        if (s < 86400) return Math.floor(s / 3600) + "h";
        return Qt.formatDate(t, "d MMM");
    }

    width: ListView.view.width
    spacing: 4

    RowLayout {
        visible: item.modelData.first
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 8
        IconImage {
            readonly property string src: NotificationManager.iconFor(item.modelData.appIcon, "")
            visible: src !== ""
            source: src
            implicitSize: 16
        }
        BarText {
            Layout.fillWidth: true
            text: item.modelData.appName + (item.modelData.groupSize > 1 ? "  ·  " + item.modelData.groupSize : "")
            font.pixelSize: 11
            font.bold: true
            color: Theme.fgVariant
            elide: Text.ElideRight
        }
        BarText {
            visible: item.modelData.groupSize > 1
            text: "Clear"
            font.pixelSize: 10
            color: Theme.outline
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationManager.removeApp(item.modelData.appName)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + 20
        radius: Theme.rSmall
        color: Theme.surface
        border.width: item.critical ? 1 : 0
        border.color: Theme.error

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; rightMargin: 34 }
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                BarText {
                    Layout.fillWidth: true
                    text: item.modelData.summary
                    font.bold: true
                    elide: Text.ElideRight
                }
                BarText {
                    text: (item.critical ? "Urgent  ·  " : "") + item.ago(item.modelData.time)
                    color: item.critical ? Theme.error : Theme.outline
                    font.pixelSize: 10
                }
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: item.modelData.body
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.pixelSize: 11
            }
            RowLayout {
                visible: item.actions.length > 0
                Layout.topMargin: 4
                spacing: 6
                Repeater {
                    model: item.actions
                    Pill {
                        id: action
                        required property NotificationAction modelData
                        interactive: true
                        implicitHeight: 22
                        color: Theme.surfaceAlt
                        onClicked: modelData.invoke()
                        BarText { text: action.modelData.text; font.pixelSize: 10 }
                    }
                }
            }
        }

        BarText {
            anchors { top: parent.top; right: parent.right; margins: 10 }
            text: String.fromCodePoint(0xf0156) // md-close
            color: Theme.outline
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationManager.removeFromHistory(item.modelData.id)
            }
        }
    }
}
