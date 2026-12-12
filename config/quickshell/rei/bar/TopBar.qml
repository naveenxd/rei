import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs

// One floating pill spanning the screen width (end-4 style).
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + 8
    color: "transparent"
    WlrLayershell.namespace: "rei-bar"

    Rectangle {
        id: pill
        anchors { fill: parent; topMargin: 5; leftMargin: 6; rightMargin: 6; bottomMargin: 3 }
        radius: height / 2
        color: Theme.glass
        border.width: 1
        border.color: Theme.surface
        Behavior on color { ColorAnimation { duration: Theme.anim } }
    }

    RowLayout {
        anchors { left: pill.left; verticalCenter: pill.verticalCenter; leftMargin: 4 }
        spacing: 4
        Workspaces {}
        WindowTitle {}
    }

    ClockPill {
        anchors.centerIn: pill
        color: hovered ? Theme.surfaceAlt : Theme.surface
    }

    RowLayout {
        anchors { right: pill.right; verticalCenter: pill.verticalCenter; rightMargin: 4 }
        spacing: 2
        Tray {}
        PowerBadge {}
        VolumePill {}
        NetworkPill {}
        BatteryPill {}
        Pill {
            interactive: true
            color: ShellState.controlCenterOpen ? Theme.primary : hovered ? Theme.surfaceAlt : "transparent"
            onClicked: ShellState.toggleControlCenter()
            BarText {
                text: String.fromCodePoint(0xf009c) // md-bell_outline
                font.pixelSize: 15
                color: ShellState.controlCenterOpen ? Theme.fgOnPrimary : Theme.fg
            }
        }
    }
}
