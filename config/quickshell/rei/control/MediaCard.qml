import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import qs.bar

// Full-width MPRIS strip: rounded-square art left, title/artist, prev / play-pause / next.
// Prefers a playing player, else shows the first active player if one exists.
Rectangle {
    id: card
    property bool framed: true
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: framed ? 72 : 56
    radius: Theme.rNormal
    color: framed ? Theme.surface : "transparent"
    border.width: framed ? 1 : 0
    border.color: Theme.outlineVariant
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: card.framed ? 12 : 2
        anchors.rightMargin: card.framed ? 12 : 2
        spacing: 12

        // Rounded-square art with disc fallback (border-mask works in software renderer).
        Item {
            implicitWidth: 44
            implicitHeight: 44
            clip: true

            Rectangle {
                anchors.fill: parent
                radius: 10
                color: Theme.layer1
            }
            Symbol {
                anchors.centerIn: parent
                icon: "disc"
                font.pixelSize: 22
                color: Theme.outline
            }
            Image {
                id: artImg
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                sourceSize.width: 88
                sourceSize.height: 88
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
            }
            Rectangle {
                visible: artImg.status === Image.Ready
                anchors.fill: parent
                anchors.margins: -6
                radius: 16
                color: "transparent"
                border.width: 6
                border.color: card.framed ? Theme.surface : Theme.bg
            }
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: "transparent"
                border.width: 1
                border.color: Theme.outlineVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            BarText {
                Layout.fillWidth: true
                text: card.player?.trackTitle || card.player?.identity || ""
                font.pixelSize: 13
                font.weight: Font.DemiBold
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

        RowLayout {
            spacing: 4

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
                    implicitWidth: isMain ? 36 : 28
                    implicitHeight: isMain ? 36 : 28

                    Rectangle {
                        visible: isMain && parent.canAct
                        anchors.fill: parent
                        radius: height / 2
                        color: mainHover.containsMouse ? Qt.lighter(Theme.primary, 1.08) : Theme.primary
                        Behavior on color { ColorAnimation { duration: Theme.anim } }
                    }
                    Symbol {
                        anchors.centerIn: parent
                        icon: modelData.icon || (card.player?.isPlaying ? "player-pause" : "player-play")
                        fill: true
                        font.pixelSize: isMain ? 18 : 17
                        color: isMain ? Theme.fgOnPrimary : (mainHover.containsMouse ? Theme.fg : Theme.fgVariant)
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
