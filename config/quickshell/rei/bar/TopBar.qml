import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs
import qs.services

// One floating pill spanning the screen width (end-4 style): darkest layer, grouped modules.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + 16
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
        anchors { fill: parent; topMargin: 8; leftMargin: 10; rightMargin: 10; bottomMargin: 8 }
        radius: height / 2
        color: Theme.bg
        Elevation { corner: pill.radius; spread: 7 }
        border.width: 1
        border.color: Theme.hairline
        Behavior on color { ColorAnimation { duration: Theme.anim } }

        // Scrolling on empty bar space: left half brightness, right half volume (5% per notch).
        // Modules with their own scroll (workspaces, volume) sit above and take it first.
        WheelHandler {
            property real acc: 0
            onWheel: event => {
                acc += event.angleDelta.y;
                const steps = Math.trunc(acc / 120);
                if (!steps) return;
                acc -= steps * 120;
                if (point.position.x < pill.width / 2) {
                    if (Brightness.device) Brightness.set(Math.max(0.01, Math.min(1, (Brightness.pending >= 0 ? Brightness.pending : Brightness.value) + steps * 0.05)));
                } else {
                    const a = Pipewire.defaultAudioSink?.audio;
                    if (a) a.volume = Math.max(0, Math.min(1, a.volume + steps * 0.05));
                }
            }
        }
    }

    RowLayout {
        anchors { left: pill.left; verticalCenter: pill.verticalCenter; leftMargin: 7 }
        spacing: 6
        Loader { active: Prefs.barLogo; visible: active; sourceComponent: DistroLogo {} }
        Loader { active: Prefs.barWorkspaces; visible: active; sourceComponent: Workspaces {} }
    }

    // Clock, recording and resources: separate pills, centred as one row, so the clock alone sits
    // in the middle and the row stays there as others join it.
    RowLayout {
        anchors.centerIn: pill
        spacing: 6
        RecordPill {}
        ClockPill {}
        Loader {
            active: Prefs.barResources
            visible: active && bar.width > 2 * status.implicitWidth + 540
            sourceComponent: ResourcesPill {}
        }
    }

    RowLayout {
        id: status
        anchors { right: pill.right; verticalCenter: pill.verticalCenter; rightMargin: 7 }
        spacing: 6
        Loader { active: Prefs.barTray; visible: active; sourceComponent: Tray {} }
        DndPill {}
        CaffeinePill {}
        Group {
            VolumePill {}
            BluetoothPill {}
            NetworkPill {}
            BatteryPill {}
        }
        Pill {
            interactive: true
            color: ShellState.controlCenterOpen ? Theme.primary : hovered ? Theme.surfaceAlt : Theme.primaryContainer
            onClicked: ShellState.toggleControlCenter()
            Symbol {
                icon: "menu-2"
                font.pixelSize: 18
                color: ShellState.controlCenterOpen ? Theme.fgOnPrimary : Theme.fgOnPrimaryContainer
            }
        }
    }
}
