import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.bar

// Popup toast: round app badge, app name, one-line summary, two-line body, action pills.
// Critical ones get an error-colored accent bar and border tint instead of a full red frame.
Rectangle {
    id: card
    required property Notification modelData
    readonly property string iconSource: NotificationManager.iconFor(modelData.appIcon, modelData.image)
    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
    readonly property var actions: Array.from(modelData.actions).filter(a => a.identifier !== "default")
    // Clicking the popup runs the app's default action, if it has one, and hides the popup; the
    // notification stays in the Control Center until dismissed there.
    function activate() {
        Array.from(modelData.actions).find(a => a.identifier === "default")?.invoke();
        NotificationManager.hidePopup(modelData);
    }

    width: 352
    implicitHeight: content.implicitHeight + 26
    radius: Theme.rNormal
    color: Theme.bg
    border.width: 1
    border.color: critical ? Qt.alpha(Theme.error, 0.6) : Theme.outlineVariant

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

    // Accent bar for critical notifications, inside the left edge.
    Rectangle {
        visible: card.critical
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 10; leftMargin: 5 }
        width: 3
        radius: 2
        color: Theme.error
    }

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 13; rightMargin: 30 }
        spacing: 12

        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 36
            implicitHeight: 36
            radius: 18
            color: Theme.layer1
            IconImage {
                anchors.centerIn: parent
                implicitSize: 22
                source: card.iconSource
                visible: card.iconSource !== ""
            }
            Symbol {
                anchors.centerIn: parent
                visible: card.iconSource === ""
                icon: "bell"
                font.pixelSize: 18
                color: Theme.fgVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            BarText {
                Layout.fillWidth: true
                text: card.modelData.appName + (card.critical ? "  ·  Urgent" : "")
                color: card.critical ? Theme.error : Theme.outline
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                text: card.modelData.summary
                textFormat: Text.PlainText
                font.bold: true
                maximumLineCount: 1
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.modelData.body
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.pixelSize: 11
                color: Theme.fgVariant
            }

            RowLayout {
                visible: card.actions.length > 0
                Layout.topMargin: 8
                spacing: 6
                Repeater {
                    model: card.actions
                    Pill {
                        id: action
                        required property NotificationAction modelData
                        interactive: true
                        implicitHeight: 26
                        padding: 12
                        color: hovered ? Theme.surfaceAlt : Theme.surface
                        onClicked: { modelData.invoke(); NotificationManager.hidePopup(card.modelData); }
                        BarText { text: action.modelData.text; font.pixelSize: 11 }
                    }
                }
            }
        }
    }

    // Dismiss, shown on hover: hides the popup (the Control Center keeps the notification).
    Rectangle {
        anchors { top: parent.top; right: parent.right; margins: 8 }
        width: 22
        height: 22
        radius: 11
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
        color: closeArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        Symbol { anchors.centerIn: parent; icon: "x"; font.pixelSize: 13; color: Theme.fgVariant }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: NotificationManager.hidePopup(card.modelData)
        }
    }
}
