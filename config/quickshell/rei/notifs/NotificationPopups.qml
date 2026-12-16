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
        margins { top: 4; right: 6 }
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rei-notifications"
        WlrLayershell.keyboardFocus: NotificationManager.replying ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None // never steal focus on arrival; only when Reply is clicked
        implicitWidth: stack.implicitWidth + 4
        implicitHeight: stack.implicitHeight + 2
        color: "transparent"

        Column {
            id: stack
            x: 2
            spacing: 6
            Repeater {
                model: NotificationManager.popups
                NotificationCard {}
            }
        }
    }
}
