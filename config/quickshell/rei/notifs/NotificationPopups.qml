import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Top-right popup stack. The window exists only while popups are live, and not while the Control
// Center (which lists them) is open.
LazyLoader {
    active: NotificationManager.popups.length > 0 && !ShellState.controlCenterOpen

    PanelWindow {
        anchors { top: true; right: true }
        margins { top: 6; right: 8 }
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rei-notifications"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand // the reply field takes keys once clicked
        implicitWidth: 352
        implicitHeight: stack.implicitHeight
        color: "transparent"

        Column {
            id: stack
            spacing: 8
            Repeater {
                model: NotificationManager.popups
                NotificationCard {}
            }
        }
    }
}
