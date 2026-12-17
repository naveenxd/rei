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
    readonly property bool waiting: tried && !flow.isResponseRequired && !flow.isCompleted
    readonly property string error: flow.supplementaryIsError && flow.supplementaryMessage ? flow.supplementaryMessage
        : tried && flow.failed ? "Wrong password, try again" : ""

    function submit() {
        // An empty submit would count as a failed attempt (pam_faillock locks after 3).
        if (!flow.isResponseRequired || field.text === "") return;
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

    // Dim backdrop. Clicks on it do nothing: a stray click must not cancel the request.
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.barBg, 0.5)
        MouseArea { anchors.fill: parent }
    }

    // Button in the Control Center's style: rounded, filled when primary, key hint after the label.
    component Button: Rectangle {
        id: b
        property string label
        property string key
        property bool primary: false
        property bool enabled: true
        signal clicked()
        implicitWidth: bRow.implicitWidth + 32
        implicitHeight: 38
        radius: 19
        color: primary ? Theme.primary : bArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        opacity: enabled ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: Theme.anim } }
        RowLayout {
            id: bRow
            anchors.centerIn: parent
            spacing: 8
            BarText { text: b.label; font.weight: Font.DemiBold; color: b.primary ? Theme.fgOnPrimary : Theme.fg }
            BarText { text: b.key; font.pixelSize: 10; color: b.primary ? Theme.fgOnPrimary : Theme.fgVariant; opacity: 0.7 }
        }
        MouseArea {
            id: bArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: b.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (b.enabled) b.clicked()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 400
        height: col.implicitHeight + 40
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 0

            // Header: shield badge (with the requesting app's icon on its corner, if it has one),
            // the action, the user.
            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: 22
                    color: Theme.primaryContainer
                    Symbol {
                        anchors.centerIn: parent
                        icon: "shield-lock"
                        fill: true
                        font.pixelSize: 22
                        color: Theme.fgOnPrimaryContainer
                    }
                    IconImage {
                        anchors { right: parent.right; bottom: parent.bottom; margins: -2 }
                        implicitSize: 18
                        source: win.flow.iconName ? Quickshell.iconPath(win.flow.iconName, true) : ""
                        visible: status === Image.Ready
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    BarText {
                        Layout.fillWidth: true
                        text: win.flow.message || "Authentication required"
                        textFormat: Text.PlainText
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: "Authenticating as " + win.user
                        font.pixelSize: 11
                        color: Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: win.flow.actionId
                        font.pixelSize: 10
                        color: Theme.outline
                        elide: Text.ElideMiddle
                    }
                }
            }

            // Password field: focus ring in the primary color, red after a failed attempt.
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 18
                implicitHeight: 42
                radius: Theme.rSmall
                color: Theme.layer1
                border.width: field.activeFocus || win.error ? 2 : 1
                border.color: win.error ? Theme.error : field.activeFocus ? Theme.primary : Theme.outlineVariant
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 6 }
                    spacing: 6
                    TextInput {
                        id: field
                        Layout.fillWidth: true
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: win.show || win.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        color: Theme.fg
                        selectionColor: Theme.primaryContainer
                        font.family: Theme.font
                        font.pixelSize: 13
                        clip: true
                        focus: true
                        enabled: win.flow.isResponseRequired
                        onAccepted: win.submit()
                        Keys.onEscapePressed: win.cancel()
                        // Placeholder; after a failed attempt (the field is cleared) it shows the error,
                        // so no extra row is needed.
                        RowLayout {
                            visible: !field.text
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Symbol { visible: win.error !== "" && !win.waiting; icon: "alert-circle"; font.pixelSize: 15; color: Theme.error }
                            BarText {
                                Layout.fillWidth: true
                                text: win.waiting ? "Checking…" : win.error || (win.flow.inputPrompt || "Password").replace(/:\s*$/, "")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.pixelSize: 13
                                color: win.error && !win.waiting ? Theme.error : Theme.outline
                            }
                        }
                    }
                    // Show/hide: a bare icon with a round hover.
                    Rectangle {
                        implicitWidth: 30
                        implicitHeight: 30
                        radius: 15
                        color: eyeArea.containsMouse ? Theme.surface : "transparent"
                        Symbol {
                            anchors.centerIn: parent
                            icon: win.show ? "eye-off" : "eye"
                            font.pixelSize: 17
                            color: Theme.fgVariant
                        }
                        MouseArea {
                            id: eyeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.show = !win.show
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 14
                spacing: 8
                // Equal halves of the card's width.
                Button { Layout.fillWidth: true; Layout.preferredWidth: 1; label: "Cancel"; key: "Esc"; onClicked: win.cancel() }
                Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    label: win.waiting ? "Checking" : "Authenticate"
                    key: "Enter"
                    primary: true
                    enabled: win.flow.isResponseRequired && field.text !== ""
                    onClicked: win.submit()
                }
            }
        }
    }
}
