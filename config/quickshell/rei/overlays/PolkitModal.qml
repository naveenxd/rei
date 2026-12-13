import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Polkit
import qs
import qs.bar

// Password prompt for polkit (pkexec, systemctl, the Updates page, ...). shell.qml registers the
// agent and loads this only while a request is open. Enter submits, Esc cancels. The password goes
// straight to polkit (AuthFlow.submit) and is cleared from the field after each attempt.
PanelWindow {
    id: win
    required property AuthFlow flow
    readonly property string user: Quickshell.env("USER")
    property bool show: false
    property bool tried: false // an attempt was made: a new prompt after it means it failed

    function submit() {
        if (!flow.isResponseRequired) return;
        tried = true;
        flow.submit(field.text);
        field.text = "";
    }
    function cancel() { flow.cancelAuthenticationRequest(); }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-polkit"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Rectangle {
        anchors.centerIn: parent
        width: 440
        height: col.implicitHeight + 44
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
            spacing: 14

            RowLayout {
                spacing: 12
                Item {
                    implicitWidth: 40
                    implicitHeight: 40
                    IconImage {
                        id: appIcon
                        anchors.fill: parent
                        source: win.flow.iconName ? Quickshell.iconPath(win.flow.iconName, true) : ""
                        visible: status === Image.Ready
                    }
                    Symbol {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        icon: "shield-lock"
                        fill: true
                        font.pixelSize: 30
                        color: Theme.primary
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    BarText { text: "Authentication required"; font.pixelSize: 15; font.bold: true }
                    BarText {
                        Layout.fillWidth: true
                        text: win.flow.actionId
                        font.pixelSize: 10
                        color: Theme.outline
                        elide: Text.ElideMiddle
                    }
                }
            }

            BarText {
                Layout.fillWidth: true
                text: win.flow.message
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
            BarText {
                text: "As " + win.user
                font.pixelSize: 11
                color: Theme.fgVariant
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Theme.rSmall
                color: Theme.layer1
                border.width: 1
                border.color: errorText.visible ? Theme.error : field.activeFocus ? Theme.primary : Theme.outlineVariant
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 8 }
                    spacing: 8
                    TextInput {
                        id: field
                        Layout.fillWidth: true
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: win.show || win.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        focus: true
                        enabled: win.flow.isResponseRequired
                        onAccepted: win.submit()
                        Keys.onEscapePressed: win.cancel()
                        BarText {
                            visible: !field.text
                            anchors.verticalCenter: parent.verticalCenter
                            text: (win.flow.inputPrompt || "Password").replace(/:\s*$/, "")
                            color: Theme.outline
                        }
                    }
                    Symbol {
                        icon: win.show ? "eye-off" : "eye"
                        font.pixelSize: 18
                        color: Theme.fgVariant
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.show = !win.show
                        }
                    }
                }
            }

            BarText {
                id: errorText
                Layout.fillWidth: true
                readonly property string msg: win.flow.supplementaryIsError && win.flow.supplementaryMessage ? win.flow.supplementaryMessage
                    : win.tried && win.flow.failed ? "Wrong password, try again." : ""
                visible: msg !== ""
                text: msg
                wrapMode: Text.Wrap
                font.pixelSize: 11
                color: Theme.error
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                BarText { Layout.fillWidth: true; text: "Enter to confirm · Esc to cancel"; font.pixelSize: 10; color: Theme.outline }
                Repeater {
                    model: [{ label: "Cancel", strong: false }, { label: "Authenticate", strong: true }]
                    Rectangle {
                        id: btn
                        required property var modelData
                        implicitWidth: btnText.implicitWidth + 28
                        implicitHeight: 32
                        radius: 16
                        color: modelData.strong ? Theme.primary : btnArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                        opacity: modelData.strong && !win.flow.isResponseRequired ? 0.5 : 1
                        BarText { id: btnText; anchors.centerIn: parent; text: btn.modelData.label; font.bold: true; color: btn.modelData.strong ? Theme.fgOnPrimary : Theme.fg }
                        MouseArea {
                            id: btnArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: btn.modelData.strong ? win.submit() : win.cancel()
                        }
                    }
                }
            }
        }
    }
}
