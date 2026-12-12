import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"

    RowLayout {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 8 }
        spacing: 6
        Workspaces {}
        WindowTitle {}
    }

    ClockPill { anchors.centerIn: parent }

    RowLayout {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 8 }
        spacing: 6
        Tray {}
        VolumePill {}
        NetworkPill {}
        BatteryPill {}
        Pill {
            interactive: true
            color: ShellState.controlCenterOpen ? Theme.primary : Theme.surface
            onClicked: ShellState.toggleControlCenter()
            BarText {
                text: String.fromCodePoint(0xf009c) // md-bell_outline
                font.pixelSize: 15
                color: ShellState.controlCenterOpen ? Theme.fgOnPrimary : Theme.fg
            }
        }
    }
}
