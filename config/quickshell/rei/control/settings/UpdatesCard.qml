import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.services

// Home's summary of updates and system health; opens the Updates page (Settings tab 9).
Card {
    id: card
    spacing: 0
    Component.onCompleted: Updates.checkIfStale()

    readonly property var r: Updates.results
    readonly property string detail: Updates.checking ? "Querying repositories, AUR, and remotes…"
        : !Updates.checkedAt ? "Tap to check for system and rei updates"
        : [["system", "Pacman"], ["aur", "AUR"], ["flatpak", "Flatpak"], ["rei", "rei"]]
            .filter(([k]) => r[k]?.n > 0).map(([k, n]) => r[k].n + " " + n)
            .concat(Updates.problems ? [Updates.problems + " health issue" + (Updates.problems > 1 ? "s" : "")] : []).join("  ·  ")
          || "Checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm")

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: Updates.total > 0 ? Theme.primary : Theme.surface
            border.width: Updates.total > 0 ? 0 : 1
            border.color: Theme.outlineVariant
            Symbol {
                anchors.centerIn: parent
                icon: "refresh"
                color: Updates.total > 0 ? Theme.fgOnPrimary : Theme.fgVariant
                RotationAnimation on rotation { running: Updates.checking; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            BarText { text: Updates.headline; font.pixelSize: 15; font.weight: Font.DemiBold }
            BarText { Layout.fillWidth: true; text: card.detail; font.pixelSize: 11; color: Theme.fgVariant; elide: Text.ElideRight }
        }
        Rectangle {
            visible: Updates.checkedAt !== null || Updates.checking
            implicitWidth: statusText.implicitWidth + 16
            implicitHeight: 24
            radius: 12
            color: Updates.total > 0 ? Theme.primaryContainer : Theme.surface
            border.width: Updates.total > 0 ? 0 : 1
            border.color: Theme.outlineVariant
            BarText {
                id: statusText
                anchors.centerIn: parent
                text: Updates.checking ? "Checking" : Updates.total > 0 ? Updates.total + " ready" : "Up to date"
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: Updates.total > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant
            }
        }
        Symbol { icon: "chevron-right"; color: Theme.fgVariant }
    }
    MouseArea {
        parent: card
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ShellState.settingsTab = 9
    }
}
