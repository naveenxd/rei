import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import qs.control

// Compact Now Playing pill in the bar (event-driven MPRIS; hover opens MediaCard).
Pill {
    id: root
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    visible: player !== null
    interactive: true
    padding: 10
    rowSpacing: 7
    color: hovered ? Theme.surface : Theme.layer1
    onClicked: if (player?.canTogglePlaying) player.togglePlaying()
    onScrolled: steps => {
        if (!player) return;
        if (steps > 0 && player.canGoPrevious) player.previous();
        else if (steps < 0 && player.canGoNext) player.next();
    }

    // Circular album art with music/pause fallback (border-mask works in software renderer).
    Item {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 18
        implicitHeight: 18
        clip: true

        Symbol {
            anchors.centerIn: parent
            visible: pillArt.status !== Image.Ready
            icon: root.player?.isPlaying ? "music" : "player-pause"
            fill: root.player?.isPlaying ?? false
            font.pixelSize: 14
            color: root.player?.isPlaying ? Theme.primary : Theme.fgVariant
        }
        Image {
            id: pillArt
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            sourceSize.width: 36
            sourceSize.height: 36
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            opacity: status === Image.Ready ? 1 : 0
        }
        Rectangle {
            visible: pillArt.status === Image.Ready
            anchors.fill: parent
            anchors.margins: -6
            radius: 15
            color: "transparent"
            border.width: 6
            border.color: root.color
        }
    }
    BarText {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: 150
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.player?.trackTitle || root.player?.identity || ""
    }

    BarPopup {
        owner: root
        content: MediaCard { implicitWidth: 300; framed: false }
    }
}
