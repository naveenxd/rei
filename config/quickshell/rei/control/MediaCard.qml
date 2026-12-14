import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import qs.bar

// Compact MPRIS player: prefers a playing player, else the first one. The centred play/pause
// button gets a filled bubble while hovered or playing; unavailable transport actions dim.
Rectangle {
    id: card
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: 76
    radius: Theme.rNormal
    color: Theme.surface
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        Rectangle {
            implicitWidth: 56
            implicitHeight: 56
            radius: Theme.rSmall
            clip: true
            color: Theme.surfaceAlt
            Symbol {
                anchors.centerIn: parent
                icon: "music"
                font.pixelSize: 26
                color: Theme.fgVariant
            }
            Image {
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                sourceSize.width: 112
                sourceSize.height: 112
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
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
                visible: text !== ""
                text: card.player?.trackArtist ?? ""
                color: Theme.outline
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Repeater {
            model: [
                { icon: "player-skip-back", act: () => card.player.previous(), ok: () => card.player?.canGoPrevious },
                { icon: "", act: () => card.player.togglePlaying(), ok: () => card.player?.canTogglePlaying },
                { icon: "player-skip-forward", act: () => card.player.next(), ok: () => card.player?.canGoNext }
            ]
            delegate: Item {
                required property var modelData
                readonly property bool isMain: modelData.icon === ""
                readonly property bool canAct: !!modelData.ok()
                implicitWidth: isMain ? 44 : 30
                implicitHeight: isMain ? 44 : 30

                Rectangle {
                    visible: isMain && parent.canAct
                    anchors.centerIn: parent
                    width: mainHover.containsMouse || card.player?.isPlaying ? 40 : 34
                    height: width
                    radius: width / 2
                    color: mainHover.containsMouse ? Theme.primary : Theme.surfaceAlt
                    Behavior on width { NumberAnimation { duration: Theme.anim } }
                    Behavior on color { ColorAnimation { duration: Theme.anim } }
                }
                Symbol {
                    anchors.centerIn: parent
                    icon: modelData.icon || (card.player?.isPlaying ? "player-pause" : "player-play")
                    fill: true
                    font.pixelSize: isMain ? 24 : 22
                    color: isMain && (mainHover.containsMouse || card.player?.isPlaying) ? Theme.fgOnPrimary : Theme.fg
                    opacity: canAct ? 1 : 0.35
                }
                MouseArea {
                    id: mainHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: canAct ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (canAct) modelData.act()
                }
            }
        }
    }
}
