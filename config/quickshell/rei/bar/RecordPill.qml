import QtQuick
import Quickshell
import qs

// Shown while scripts/record.sh records: blinking dot and elapsed time; hover shows stop, click stops.
Pill {
    id: pill
    visible: ShellState.recording
    interactive: true
    padding: 10
    rowSpacing: 6
    color: hovered ? Theme.error : Qt.alpha(Theme.error, 0.18)
    onClicked: Quickshell.execDetached([Quickshell.shellDir + "/scripts/record.sh", "stop"])

    property int elapsed: 0
    function tick() { pill.elapsed = Math.max(0, Math.floor(Date.now() / 1000 - ShellState.recordingSince)); }
    // 1 s tick only while recording.
    Timer {
        running: ShellState.recording
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: pill.tick()
    }

    BarText {
        // md-stop on hover, else md-record (blinks with the seconds).
        text: String.fromCodePoint(pill.hovered ? 0xf04db : 0xf044a)
        font.pixelSize: 14
        color: pill.hovered ? Theme.barBg : Theme.error
        opacity: pill.hovered || pill.elapsed % 2 === 0 ? 1 : 0.35
    }
    BarText {
        readonly property int h: Math.floor(pill.elapsed / 3600)
        text: (h ? h + ":" : "") + String(Math.floor(pill.elapsed % 3600 / 60)).padStart(2, "0") + ":" + String(pill.elapsed % 60).padStart(2, "0")
        font.bold: true
        font.features: { "tnum": 1 }
        color: pill.hovered ? Theme.barBg : Theme.error
    }
    BarText {
        visible: Prefs.recordAudio
        text: String.fromCodePoint(0xf036c) // md-microphone
        font.pixelSize: 12
        color: pill.hovered ? Theme.barBg : Theme.error
    }
}
