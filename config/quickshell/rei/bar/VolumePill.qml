import QtQuick
import Quickshell.Services.Pipewire

Pill {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    visible: sink !== null
    interactive: true
    onClicked: if (sink?.audio) sink.audio.muted = !muted
    onScrolled: steps => {
        if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1, volume + steps * 0.05));
    }

    // Binds the sink so its audio properties are live.
    PwObjectTracker { objects: [root.sink] }

    BarText {
        // md-volume_off / low / medium / high
        text: String.fromCodePoint(root.muted ? 0xf0581 : root.volume < 0.34 ? 0xf057f : root.volume < 0.67 ? 0xf0580 : 0xf057e)
        font.pixelSize: 15
    }
    BarText { text: Math.round(root.volume * 100) + "%" }
}
