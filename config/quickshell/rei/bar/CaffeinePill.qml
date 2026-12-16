import QtQuick
import qs
import qs.services

// Shown while Stay awake is on; click turns it off.
Pill {
    visible: Caffeine.active
    interactive: true
    onClicked: Caffeine.active = false
    Symbol {
        icon: "mug"
        fill: true
        font.pixelSize: 15
        color: Theme.primary
    }
}
