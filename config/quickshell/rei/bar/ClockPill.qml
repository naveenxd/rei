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
        font.bold: true
        text: Qt.formatDateTime(clock.date, "ddd dd MMM   hh:mm AP")
    }

    BarPopup {
        owner: root
        content: Calendar {}
    }
}
