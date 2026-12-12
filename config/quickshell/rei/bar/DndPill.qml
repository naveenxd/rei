import QtQuick
import qs
import qs.notifs

// Shown while Do Not Disturb is on; click turns it off.
Pill {
    visible: NotificationManager.dndEnabled
    interactive: true
    onClicked: NotificationManager.dndEnabled = false
    BarText {
        text: String.fromCodePoint(0xf009b) // md-bell_off
        font.pixelSize: 15
        color: Theme.primary
    }
}
