import QtQuick
import qs
import qs.services

// Shown while Stay awake is on; click turns it off.
Pill {
    visible: Caffeine.active
    interactive: true
    onClicked: Caffeine.active = false
    BarText {
        text: String.fromCodePoint(0xf0176) // md-coffee
        font.pixelSize: 15
        color: Theme.primary
    }
}
