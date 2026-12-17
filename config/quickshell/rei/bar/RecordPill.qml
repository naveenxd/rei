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

    Item {
        implicitWidth: 14
        implicitHeight: 14
        Symbol {
            visible: pill.hovered
            anchors.centerIn: parent
            icon: "player-stop"
            font.pixelSize: 14
            color: Theme.barBg
        }
        Rectangle {
            visible: !pill.hovered
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: Theme.error
            opacity: pill.elapsed % 2 === 0 ? 1 : 0.35
        }
    }
    BarText {
        readonly property int h: Math.floor(pill.elapsed / 3600)
        text: (h ? h + ":" : "") + String(Math.floor(pill.elapsed % 3600 / 60)).padStart(2, "0") + ":" + String(pill.elapsed % 60).padStart(2, "0")
        font.family: Theme.mono
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
        color: pill.hovered ? Theme.barBg : Theme.error
    }
    Symbol {
        visible: Prefs.recordAudio
        icon: "microphone"
        fill: true
        font.pixelSize: 12
        color: pill.hovered ? Theme.barBg : Theme.error
    }
}
