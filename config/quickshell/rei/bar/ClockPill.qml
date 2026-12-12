import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Pill {
    id: root
    property bool open: false

    interactive: true
    onClicked: open = !open

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    BarText {
        font.bold: true
        text: Qt.formatDateTime(clock.date, "ddd dd MMM   hh:mm AP")
    }

    // Created only while open: no hidden window or textures.
    LazyLoader {
        active: root.open

        PopupWindow {
            id: popup
            visible: true
            color: "transparent"
            anchor.item: root
            anchor.rect.x: (root.width - width) / 2
            anchor.rect.y: root.height + 8
            implicitWidth: calendar.implicitWidth
            implicitHeight: calendar.implicitHeight

            Calendar { id: calendar; anchors.fill: parent }

            // Close on click outside the popup and the bar (the bar click toggles it).
            HyprlandFocusGrab {
                active: true
                windows: [popup, root.QsWindow.window]
                onCleared: root.open = false
            }
        }
    }
}
