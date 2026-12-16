import QtQuick
import Quickshell
import qs

// Time and date; calendar on hover.
Pill {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    color: hovered ? Theme.surfaceAlt : "transparent"
    rowSpacing: 12
    BarText {
        visible: Prefs.clockDate
        color: Theme.fgVariant
        text: Qt.formatDateTime(clock.date, "ddd, d MMM")
    }
    Rectangle {
        visible: Prefs.clockDate
        implicitWidth: 4
        implicitHeight: 4
        radius: 2
        color: Theme.primary
    }
    BarText {
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        font.pixelSize: 16
        text: Qt.formatDateTime(clock.date, "h:mm AP")
    }
    BarText {
        visible: FocusTimer.active
        text: FocusTimer.label
        color: Theme.primary
        font.features: ({ "tnum": 1 })
    }

    BarPopup {
        owner: root
        content: Calendar {}
    }
}
