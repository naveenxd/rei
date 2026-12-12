import QtQuick
import Quickshell
import qs

// Shown while scripts/record.sh is recording; click stops it.
Pill {
    visible: ShellState.recording
    interactive: true
    color: Theme.error
    onClicked: Quickshell.execDetached([Quickshell.shellDir + "/scripts/record.sh", "stop"])

    BarText {
        text: String.fromCodePoint(0xf044a) + "  REC" // md-record_rec
        font.bold: true
        color: Theme.barBg
    }
}
