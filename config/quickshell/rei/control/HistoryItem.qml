import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.bar
import qs.notifs

// One Control Center notification. The first of an app's group carries the app header (icon,
// name, count badge, clear the app's notifications). Actions show while the app keeps it open.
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
    spacing: 6

    // App header.
    RowLayout {
        visible: item.modelData.first
        Layout.fillWidth: true
        Layout.topMargin: 6
        Layout.leftMargin: 4
        spacing: 8
        IconImage {
            id: appIcon
            readonly property string src: NotificationManager.iconFor(item.modelData.appIcon, "")
            visible: src !== ""
            source: src
            implicitSize: 16
        }
        Symbol { visible: !appIcon.visible; icon: "bell"; font.pixelSize: 15; color: Theme.fgVariant }
        BarText {
            text: item.modelData.appName
            font.pixelSize: 11
            font.bold: true
            color: Theme.fgVariant
            elide: Text.ElideRight
            Layout.maximumWidth: 220
        }
        Rectangle {
            visible: item.modelData.groupSize > 1
            implicitWidth: Math.max(18, countText.implicitWidth + 10)
            implicitHeight: 16
            radius: 8
            color: Theme.surface
            BarText { id: countText; anchors.centerIn: parent; text: item.modelData.groupSize; font.pixelSize: 9; color: Theme.fgVariant }
        }
        Item { Layout.fillWidth: true }
        Rectangle {
            implicitWidth: 22
            implicitHeight: 22
            radius: 11
            color: clearArea.containsMouse ? Theme.surface : "transparent"
            Symbol { anchors.centerIn: parent; icon: "clear-all"; font.pixelSize: 14; color: clearArea.containsMouse ? Theme.fg : Theme.outline }
            MouseArea {
                id: clearArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationManager.removeApp(item.modelData.appName)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + 22
        radius: Theme.rSmall
        color: cardHover.hovered ? Theme.surface : Theme.layer1
        Behavior on color { ColorAnimation { duration: Theme.anim } }
        HoverHandler { id: cardHover }

        // Critical: accent bar inside the left edge.
        Rectangle {
            visible: item.critical
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 8; leftMargin: 4 }
            width: 3
            radius: 2
            color: Theme.error
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11; leftMargin: 14 }
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                BarText {
                    Layout.fillWidth: true
                    text: item.modelData.summary
                    textFormat: Text.PlainText
                    font.bold: true
                    elide: Text.ElideRight
                }
                // Time, or dismiss while hovered (same spot, so nothing moves).
                Item {
                    implicitWidth: Math.max(timeText.implicitWidth, 20)
                    implicitHeight: 18
                    BarText {
                        id: timeText
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        visible: !cardHover.hovered
                        text: (item.critical ? "Urgent · " : "") + item.ago(item.modelData.time)
                        color: item.critical ? Theme.error : Theme.outline
                        font.pixelSize: 10
                    }
                    Rectangle {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        visible: cardHover.hovered
                        width: 20
                        height: 20
                        radius: 10
                        color: xArea.containsMouse ? Theme.surfaceAlt : "transparent"
                        Symbol { anchors.centerIn: parent; icon: "x"; font.pixelSize: 13; color: Theme.fgVariant }
                        MouseArea {
                            id: xArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationManager.removeFromHistory(item.modelData.id)
                        }
                    }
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
                color: Theme.fgVariant
            }
            RowLayout {
                visible: item.actions.length > 0
                Layout.topMargin: 6
                spacing: 6
                Repeater {
                    model: item.actions
                    Pill {
                        id: action
                        required property NotificationAction modelData
                        interactive: true
                        implicitHeight: 24
                        padding: 10
                        color: hovered ? Theme.surfaceAlt : Theme.surface
                        onClicked: modelData.invoke()
                        BarText { text: action.modelData.text; font.pixelSize: 10 }
                    }
                }
            }
        }
    }
}
