import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.bar

// Popup toast: compact header (app icon + tracked app name + dismiss), bold summary,
// body, optional rounded thumbnail, and inline actions/reply (NotifExtras).
Rectangle {
    id: card
    required property Notification modelData
    readonly property string iconSource: NotificationManager.iconFor(modelData.appIcon, modelData.appIcon ? "" : modelData.image)
    readonly property string thumb: modelData.appIcon ? modelData.image : ""
    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical

    function activate() {
        Array.from(modelData.actions).find(a => a.identifier === "default")?.invoke();
        NotificationManager.hidePopup(modelData);
    }

    width: 328
    implicitHeight: content.implicitHeight + 16
    radius: Theme.rNormal
    color: Theme.bg
    border.width: 1
    border.color: critical ? Theme.error : Theme.outlineVariant

    // Hides after 5 s, paused while hovered; critical stays until clicked.
    Timer {
        interval: 5000
        running: !card.critical && !hover.hovered && !extras.typing
        onTriggered: NotificationManager.hidePopup(card.modelData)
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.activate()
    }

    // Accent bar for critical notifications, inside the left edge.
    Rectangle {
        visible: card.critical
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 10; leftMargin: 5 }
        width: 3
        radius: 2
        color: Theme.error
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8; leftMargin: card.critical ? 12 : 8 }
        spacing: 4

        // Header: app badge + app name + urgent pill + dismiss button.
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                implicitWidth: 18
                implicitHeight: 18
                radius: 5
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 12
                    source: card.iconSource
                    visible: card.iconSource !== ""
                }
                Symbol {
                    anchors.centerIn: parent
                    visible: card.iconSource === ""
                    icon: "bell"
                    font.pixelSize: 11
                    color: Theme.fgVariant
                }
            }

            BarText {
                Layout.maximumWidth: 110
                text: card.modelData.appName || "Notification"
                color: card.critical ? Theme.error : Theme.fgVariant
                font.pixelSize: 10
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            BarText {
                visible: card.modelData.summary !== ""
                text: "·"
                font.pixelSize: 11
                color: Theme.outline
            }
            BarText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: text !== ""
                text: card.modelData.summary
                textFormat: Text.PlainText
                font.pixelSize: 11
                font.weight: Font.DemiBold
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Rectangle {
                visible: card.critical
                implicitWidth: urgentText.implicitWidth + 12
                implicitHeight: 18
                radius: 9
                color: Qt.alpha(Theme.error, 0.16)
                border.width: 1
                border.color: Qt.alpha(Theme.error, 0.5)
                BarText {
                    id: urgentText
                    anchors.centerIn: parent
                    text: "Urgent"
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    color: Theme.error
                }
            }

            Rectangle {
                implicitWidth: 18
                implicitHeight: 18
                radius: 9
                opacity: hover.hovered ? 1 : 0.65
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                color: closeArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                Symbol { anchors.centerIn: parent; icon: "x"; font.pixelSize: 11; color: Theme.fgVariant }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NotificationManager.hidePopup(card.modelData)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: card.modelData.body !== "" || (card.thumb !== "" && thumbImg.status === Image.Ready)
            spacing: 8

            BarText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: text !== ""
                text: card.modelData.body.replace(/\s+/g, " ").trim()
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                font.pixelSize: 11
                color: Theme.fgVariant
            }

            Rectangle {
                visible: card.thumb !== "" && thumbImg.status === Image.Ready
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 28
                implicitHeight: 28
                radius: 6
                clip: true
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                Image {
                    id: thumbImg
                    anchors.fill: parent
                    source: card.thumb
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }

        NotifExtras {
            id: extras
            Layout.fillWidth: true
            showActions: hover.hovered || card.critical
            notification: card.modelData
            text: card.modelData.summary + " " + card.modelData.body
            onActed: NotificationManager.hidePopup(card.modelData)
        }
    }
}
