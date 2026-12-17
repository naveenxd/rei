import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs
import qs.bar
import qs.notifs

// What a notification can do besides its text, shared by the popup and the Control Center card:
// progress bar ("value" hint), copy a verification code found in the text, the app's action
// buttons, and an inline reply field for apps that offer one. `notification` is the live
// Notification, or null once the app closed it (only the code pill is left then).
ColumnLayout {
    id: root
    property var notification: null
    property string text: "" // summary + body, searched for a code
    property bool small: false // Control Center: slightly smaller pills
    property bool showActions: true
    property bool replying: false
    readonly property bool typing: replying || reply.activeFocus
    signal acted() // an action ran or a reply was sent
    onReplyingChanged: NotificationManager.replying = replying
    Component.onDestruction: if (replying) NotificationManager.replying = false

    readonly property var actions: Array.from(notification?.actions ?? []).filter(a => a.identifier !== "default" && a.identifier !== "inline-reply")
    readonly property real progress: {
        const v = notification?.hints?.value;
        return typeof v === "number" && v >= 0 && v <= 100 ? v / 100 : -1;
    }
    // A one-time code: only in texts that talk about one, so order numbers and dates are left alone.
    readonly property string code: {
        if (!/\b(code|otp|verification|verify|passcode|pin|2fa|login)\b/i.test(text)) return "";
        const m = text.match(/\b(\d{4,8})\b/) ?? text.match(/\b(\d{3})[- ](\d{3})\b/);
        return m ? (m[2] ? m[1] + m[2] : m[1]) : "";
    }
    readonly property bool canReply: notification?.hasInlineReply ?? false

    function sendReply() {
        if (!reply.text.trim() || !root.notification) return;
        root.notification.sendInlineReply(reply.text);
        reply.text = "";
        root.replying = false;
        root.acted();
    }

    visible: progress >= 0 || canReply && replying || (showActions && (code !== "" || actions.length > 0 || canReply))
    spacing: 6

    Rectangle {
        visible: root.progress >= 0
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 4
        radius: 2
        color: Theme.surfaceAlt
        Rectangle {
            width: parent.width * Math.max(0, root.progress)
            height: parent.height
            radius: 2
            color: Theme.primary
            Behavior on width { NumberAnimation { duration: Theme.anim } }
        }
    }

    Flow {
        visible: root.showActions && (root.code !== "" || root.actions.length > 0 || (root.canReply && !root.replying))
        Layout.fillWidth: true
        Layout.topMargin: 1
        spacing: 5

        Pill {
            id: replyBtn
            visible: root.canReply && !root.replying
            interactive: true
            implicitHeight: root.small ? 22 : 24
            padding: root.small ? 8 : 10
            rowSpacing: 5
            color: hovered ? Theme.surfaceAlt : Theme.surface
            onClicked: {
                root.replying = true;
                Qt.callLater(() => reply.forceActiveFocus());
            }
            Symbol { icon: "send"; font.pixelSize: 13; color: Theme.fgVariant }
            BarText { text: "Reply"; font.pixelSize: root.small ? 10 : 11 }
        }

        Pill {
            id: codePill
            visible: root.code !== ""
            interactive: true
            implicitHeight: root.small ? 24 : 26
            padding: 10
            rowSpacing: 6
            color: hovered ? Theme.primary : Theme.primaryContainer
            onClicked: { Quickshell.execDetached(["wl-copy", root.code]); root.acted(); }
            Symbol { icon: "copy"; font.pixelSize: 13; color: codePill.hovered ? Theme.fgOnPrimary : Theme.fgOnPrimaryContainer }
            BarText {
                text: "Copy " + root.code
                font.pixelSize: root.small ? 10 : 11
                font.weight: Font.DemiBold
                color: codePill.hovered ? Theme.fgOnPrimary : Theme.fgOnPrimaryContainer
            }
        }
        Repeater {
            model: root.actions
            Pill {
                id: action
                required property NotificationAction modelData
                interactive: true
                implicitHeight: root.small ? 22 : 24
                padding: root.small ? 8 : 10
                color: hovered ? Theme.surfaceAlt : Theme.surface
                onClicked: { modelData.invoke(); root.acted(); }
                BarText { text: action.modelData.text; font.pixelSize: root.small ? 10 : 11 }
            }
        }
    }

    // Inline reply: shown when Reply is clicked; Enter or the send button sends; Esc closes it.
    Rectangle {
        visible: root.canReply && root.replying
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 16
        color: Theme.layer1
        border.width: 1
        border.color: reply.activeFocus ? Theme.primary : Theme.outlineVariant
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 3 }
            spacing: 6
            TextInput {
                id: reply
                Layout.fillWidth: true
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                selectionColor: Theme.primaryContainer
                font.family: Theme.font
                font.pixelSize: 11
                clip: true
                onAccepted: root.sendReply()
                Keys.onEscapePressed: { focus = false; root.replying = false; }
                BarText {
                    visible: !reply.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.notification?.inlineReplyPlaceholder || "Reply"
                    font.pixelSize: 11
                    color: Theme.outline
                }
            }
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: reply.text ? Theme.primary : "transparent"
                Symbol {
                    anchors.centerIn: parent
                    icon: "send"
                    font.pixelSize: 14
                    color: reply.text ? Theme.fgOnPrimary : Theme.outline
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sendReply()
                }
            }
        }
    }
}
