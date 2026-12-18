import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar

// Session menu (Ctrl + Alt + Delete, Control Center power button): lock, log out, suspend, reboot,
// shut down. A transparent full-screen layer catches clicks outside the card (they close it);
// only the card is drawn. Keys: Left/Right or h/l, 1-5 to pick, Enter to run, Esc to close.
PanelWindow {
    id: win
    readonly property var actions: [
        { icon: "lock", label: "Lock", cmd: ["sh", "-c", 'pgrep -u "$USER" -x hyprlock >/dev/null || hyprlock'] },
        { icon: "logout", label: "Log out", dispatch: "hl.dsp.exit()" },
        { icon: "zzz", label: "Suspend", cmd: ["systemctl", "suspend"] },
        { icon: "rotate-clockwise", label: "Reboot", cmd: ["systemctl", "reboot"] },
        { icon: "power", label: "Shut down", cmd: ["systemctl", "poweroff"] }
    ]
    property int current: 0

    function close() { ShellState.sessionOpen = false; }
    function activate(i: int) {
        const a = actions[i];
        close();
        if (a.dispatch) Hyprland.dispatch(a.dispatch);
        else Quickshell.execDetached(a.cmd);
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-session"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea {
        anchors.fill: parent
        onClicked: win.close()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: row.implicitWidth + 36
        height: row.implicitHeight + 36
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant
        focus: true

        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape) win.close();
            else if (k === Qt.Key_Left || k === Qt.Key_H) win.current = (win.current + win.actions.length - 1) % win.actions.length;
            else if (k === Qt.Key_Right || k === Qt.Key_L || k === Qt.Key_Tab) win.current = (win.current + 1) % win.actions.length;
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) win.activate(win.current);
            else if (k >= Qt.Key_1 && k < Qt.Key_1 + win.actions.length) win.current = k - Qt.Key_1;
            else return;
            event.accepted = true;
        }

        // Clicks on the card's padding must not reach the backdrop.
        MouseArea { anchors.fill: parent }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: win.actions
                Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool selected: index === win.current
                    Layout.preferredWidth: 112
                    Layout.preferredHeight: 120
                    radius: Theme.rNormal
                    color: selected ? Theme.primary : hover.containsMouse ? Theme.surface : Theme.layer1

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        Symbol {
                            Layout.alignment: Qt.AlignHCenter
                            icon: tile.modelData.icon
                            font.pixelSize: 30
                            color: tile.selected ? Theme.fgOnPrimary : Theme.fg
                        }
                        BarText {
                            Layout.alignment: Qt.AlignHCenter
                            text: tile.modelData.label
                            font.pixelSize: 13
                            color: tile.selected ? Theme.fgOnPrimary : Theme.fg
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 20
                            implicitHeight: 16
                            radius: 4
                            color: tile.selected ? Qt.alpha(Theme.fgOnPrimary, 0.16) : Theme.surface
                            border.width: 1
                            border.color: tile.selected ? Qt.alpha(Theme.fgOnPrimary, 0.35) : Theme.outlineVariant
                            BarText {
                                anchors.centerIn: parent
                                text: tile.index + 1
                                font.family: Theme.mono
                                font.pixelSize: 9
                                color: tile.selected ? Theme.fgOnPrimary : Theme.fgVariant
                            }
                        }
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.current = tile.index
                        onClicked: win.activate(tile.index)
                    }
                }
            }
        }
    }
}
