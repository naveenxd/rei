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
    readonly property string detail: Updates.checking ? "This takes about half a minute"
        : !Updates.checkedAt ? "Not checked yet"
        : [["system", "Pacman"], ["aur", "AUR"], ["flatpak", "Flatpak"], ["rei", "rei"]]
            .filter(([k]) => r[k]?.n > 0).map(([k, n]) => r[k].n + " " + n)
            .concat(Updates.problems ? [Updates.problems + " to look at"] : []).join("  \u00b7  ")
          || "Checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm")

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: Updates.total > 0 ? Theme.primaryContainer : Theme.surface
            Symbol { anchors.centerIn: parent; icon: "refresh"; color: Updates.total > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            BarText { text: Updates.headline; font.pixelSize: 15; font.bold: true }
            BarText { Layout.fillWidth: true; text: card.detail; font.pixelSize: 11; color: Theme.fgVariant; elide: Text.ElideRight }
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
