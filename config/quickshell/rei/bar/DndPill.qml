import QtQuick
import qs
import qs.notifs

// Shown while Do Not Disturb is on; click turns it off.
Pill {
    visible: NotificationManager.dndEnabled
    interactive: true
    onClicked: Prefs.dnd = false
    Symbol {
        icon: "bell-off"
        font.pixelSize: 15
        color: Theme.primary
    }
}
