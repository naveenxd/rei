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
    readonly property string iconSource: NotificationManager.iconFor(modelData.appIcon, modelData.image)
    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
    // Clicking the popup runs the app's default action, if it has one, and hides the popup; the
    // notification stays in the Control Center until dismissed there.
    function activate() {
        Array.from(modelData.actions).find(a => a.identifier === "default")?.invoke();
        NotificationManager.hidePopup(modelData);
    }

    width: 360
    implicitHeight: content.implicitHeight + 24
    radius: Theme.rNormal
    color: Theme.bg
    border.width: critical ? 2 : 1
    border.color: critical ? Theme.error : Theme.surfaceAlt

    // Hides after 5 s, paused while hovered; critical stays until clicked.
    Timer {
        interval: 5000
        running: !card.critical && !hover.hovered
        onTriggered: NotificationManager.hidePopup(card.modelData)
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.activate()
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
                text: (card.critical ? "Urgent  \u00b7  " : "") + card.modelData.appName
                color: card.critical ? Theme.error : Theme.outline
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
                visible: Array.from(card.modelData.actions).some(a => a.identifier !== "default")
                Layout.topMargin: 6
                spacing: 6

                Repeater {
                    model: Array.from(card.modelData.actions).filter(a => a.identifier !== "default")
                    Pill {
                        id: action
                        required property NotificationAction modelData
                        interactive: true
                        implicitHeight: 24
                        color: Theme.surfaceAlt
                        onClicked: { modelData.invoke(); NotificationManager.hidePopup(card.modelData); }
                        BarText { text: action.modelData.text; font.pixelSize: 11 }
                    }
                }
            }
        }
    }
}
