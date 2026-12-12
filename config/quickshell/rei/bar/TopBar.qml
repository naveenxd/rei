import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs

// One floating pill spanning the screen width (end-4 style): darkest layer, grouped modules.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + 8
    color: "transparent"
    WlrLayershell.namespace: "rei-bar"

    // Rounded group background for a cluster of bar modules.
    component Group: Rectangle {
        default property alias content: groupRow.data
        implicitWidth: groupRow.implicitWidth + 6
        implicitHeight: Theme.pillHeight + 2
        radius: height / 2
        color: Theme.layer1
        RowLayout {
            id: groupRow
            anchors.centerIn: parent
            spacing: 0
        }
    }

    Rectangle {
        id: pill
        anchors { fill: parent; topMargin: 5; leftMargin: 5; rightMargin: 5; bottomMargin: 3 }
        radius: height / 2
        color: Theme.barBg
        border.width: 1
        border.color: Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: Theme.anim } }
    }

    RowLayout {
        anchors { left: pill.left; verticalCenter: pill.verticalCenter; leftMargin: 4 }
        spacing: 6
        DistroLogo {}
        Workspaces {}
    }

    RowLayout {
        anchors.centerIn: pill
        spacing: 6
        RecordPill {}
        ClockPill {
            color: hovered ? Theme.surface : Theme.layer1
        }
    }

    RowLayout {
        anchors { right: pill.right; verticalCenter: pill.verticalCenter; rightMargin: 4 }
        spacing: 6
        Tray {}
        Group {
            VolumePill {}
            NetworkPill {}
            BatteryPill {}
        }
        Pill {
            interactive: true
            color: ShellState.controlCenterOpen ? Theme.primary : hovered ? Theme.surface : Theme.layer1
            onClicked: ShellState.toggleControlCenter()
            BarText {
                text: String.fromCodePoint(0xf035c) // md-menu
                font.pixelSize: 15
                color: ShellState.controlCenterOpen ? Theme.fgOnPrimary : Theme.fg
            }
        }
    }
}
