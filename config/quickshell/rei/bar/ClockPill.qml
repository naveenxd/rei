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

    BarText {
        font.family: Theme.mono
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
        text: Qt.formatDateTime(clock.date, Prefs.clockDate ? "ddd dd MMM   hh:mm AP" : "hh:mm AP")
    }

    BarPopup {
        owner: root
        content: Calendar {}
    }
}
