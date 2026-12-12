import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.bar

Rectangle {
    id: card
    required property Notification modelData
    readonly property string iconSource: {
        const n = modelData;
        if (n.image) return n.image;
        if (n.appIcon.startsWith("/") || n.appIcon.startsWith("file:")) return n.appIcon;
        return n.appIcon ? Quickshell.iconPath(n.appIcon, true) : "";
    }

    width: 360
    implicitHeight: content.implicitHeight + 24
    radius: Theme.rNormal
    color: Theme.bg
    border.width: 1
    border.color: modelData.urgency === NotificationUrgency.Critical ? Theme.primary : Theme.surfaceAlt

    // 5 s auto-expire, paused while hovered; critical stays until dismissed.
    Timer {
        interval: 5000
        running: card.modelData.urgency !== NotificationUrgency.Critical && !hover.hovered
        onTriggered: card.modelData.expire()
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.modelData.dismiss()
    }

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 12

        IconImage {
            Layout.alignment: Qt.AlignTop
            implicitSize: 36
            source: card.iconSource
            visible: card.iconSource !== ""
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            BarText {
                Layout.fillWidth: true
                text: card.modelData.appName
                color: Theme.outline
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                text: card.modelData.summary
                font.bold: true
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.modelData.body
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }

            RowLayout {
                visible: card.modelData.actions.length > 0
                Layout.topMargin: 6
                spacing: 6

                Repeater {
                    model: card.modelData.actions
                    Pill {
                        id: action
                        required property NotificationAction modelData
                        interactive: true
                        implicitHeight: 24
                        color: Theme.surfaceAlt
                        onClicked: modelData.invoke()
                        BarText { text: action.modelData.text; font.pixelSize: 11 }
                    }
                }
            }
        }
    }
}
