import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import qs.bar

// Compact MPRIS player: prefers a playing player, else the first one.
Rectangle {
    id: card
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: 76
    radius: Theme.rNormal
    color: Theme.surface

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        Rectangle {
            implicitWidth: 56
            implicitHeight: 56
            color: Theme.surfaceAlt
            Image {
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(112, 112)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            BarText {
                Layout.fillWidth: true
                text: card.player?.trackTitle || card.player?.identity || ""
                font.bold: true
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                text: card.player?.trackArtist ?? ""
                color: Theme.outline
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Repeater {
            // md-skip_previous, md-play / md-pause, md-skip_next
            model: [
                { glyph: 0xf04ae, act: () => card.player.previous(), ok: () => card.player?.canGoPrevious },
                { glyph: -1, act: () => card.player.togglePlaying(), ok: () => card.player?.canTogglePlaying },
                { glyph: 0xf04ad, act: () => card.player.next(), ok: () => card.player?.canGoNext }
            ]
            BarText {
                required property var modelData
                text: String.fromCodePoint(modelData.glyph < 0 ? (card.player?.isPlaying ? 0xf03e4 : 0xf040a) : modelData.glyph)
                font.pixelSize: 22
                opacity: modelData.ok() ? 1 : 0.4
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (parent.modelData.ok()) parent.modelData.act()
                }
            }
        }
    }
}
