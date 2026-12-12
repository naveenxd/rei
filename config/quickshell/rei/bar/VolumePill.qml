import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs
import qs.control

// Volume: scroll changes it, click mutes; hover shows the device and a slider.
Pill {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string glyph: String.fromCodePoint(muted ? 0xf0581 : volume < 0.34 ? 0xf057f : volume < 0.67 ? 0xf0580 : 0xf057e)

    visible: sink !== null
    interactive: true
    onClicked: if (sink?.audio) sink.audio.muted = !muted
    onScrolled: steps => {
        if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1, volume + steps * 0.05));
    }

    // Binds the sink so its audio properties are live.
    PwObjectTracker { objects: [root.sink] }

    BarText { text: root.glyph; font.pixelSize: 15 }
    BarText { text: Math.round(root.volume * 100) + "%" }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 8
            BarText {
                text: root.sink?.nickname || root.sink?.description || "Output"
                font.bold: true
                Layout.maximumWidth: 260
                elide: Text.ElideRight
            }
            RowLayout {
                spacing: 10
                BarText {
                    text: root.glyph
                    font.pixelSize: 16
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.sink?.audio) root.sink.audio.muted = !root.muted
                    }
                }
                Slider {
                    Layout.preferredWidth: 200
                    value: root.volume
                    onMoved: v => { if (root.sink?.audio) root.sink.audio.volume = v; }
                }
                BarText { text: Math.round(root.volume * 100) + "%"; Layout.preferredWidth: 34 }
            }
        }
    }
}
