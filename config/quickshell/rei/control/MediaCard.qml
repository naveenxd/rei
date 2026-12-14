import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import qs.bar

// Full-width MPRIS strip: round art left, centre play/pause in a pill, skips at the edges.
// Unavailable actions dim. Prefers a playing player, else the first one.
Rectangle {
    id: card
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: 84
    radius: Theme.rNormal
    color: Theme.surface
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // Round art with a music-note fallback (pre-cut circle upstream is not available here,
        // so clip to a circle; this is a rounded rectangle clip, not a shader effect).
        Rectangle {
            implicitWidth: 60
            implicitHeight: 60
            radius: 30
            clip: true
            color: Theme.surfaceAlt
            Symbol {
                anchors.centerIn: parent
                icon: "music"
                font.pixelSize: 28
                color: Theme.fgVariant
            }
            Image {
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                sourceSize.width: 120
                sourceSize.height: 120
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

        // Pill: previous | play/pause (accent) | next.
        Rectangle {
            implicitWidth: pill.width
            implicitHeight: 40
            radius: 20
            color: Theme.layer1

            RowLayout {
                id: pill
                anchors.centerIn: parent
                spacing: 2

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
                        implicitWidth: isMain ? 44 : 36
                        implicitHeight: 36

                        Rectangle {
                            visible: isMain && parent.canAct
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: height / 2
                            color: mainHover.containsMouse ? Theme.primary : Theme.surfaceAlt
                            Behavior on color { ColorAnimation { duration: Theme.anim } }
                        }
                        Symbol {
                            anchors.centerIn: parent
                            icon: modelData.icon || (card.player?.isPlaying ? "player-pause" : "player-play")
                            fill: true
                            font.pixelSize: isMain ? 22 : 20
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
    }
}
