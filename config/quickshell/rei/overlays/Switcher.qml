import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.bar
import qs.services

// Alt+Tab across all workspaces, most recently used first. Keys stay in Hyprland (a `switcher` submap in
// keybinds.lua): Tab sends next/prev, releasing Alt sends commit, Escape cancel. No keyboard focus here.
PanelWindow {
    id: win
    property var clients: []
    readonly property int index: clients.length ? ((ShellState.switcherSteps % clients.length) + clients.length) % clients.length : 0

    // Commit requested before the client list arrived: apply it when it does.
    property bool pendingCommit: false
    Connections {
        target: ShellState
        function onSwitcherCommitRequested() { if (win.clients.length) win.commit(); else win.pendingCommit = true; }
        function onSwitcherCancelRequested() { win.close(); }
    }

    function close() {
        ShellState.switcherOpen = false;
        ShellState.switcherSteps = 0;
    }
    function commit() {
        const c = clients[index];
        if (c) Hyprland.dispatch(`hl.dsp.focus({ window = "address:${c.address}" })`);
        close();
    }

    implicitWidth: Math.min((screen?.width ?? 1920) - 80, Math.max(1, clients.length) * 156 + 24)
    implicitHeight: 176
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-switcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Process {
        running: true
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = JSON.parse(text || "[]").filter(c => c.mapped && c.workspace.id > 0)
                    .sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                if (list.length < 2) { win.close(); return; }
                win.clients = list;
                if (win.pendingCommit) win.commit();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 12
            orientation: ListView.Horizontal
            spacing: 6
            clip: true
            model: win.clients
            currentIndex: win.index
            highlightMoveDuration: 0

            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool current: index === win.index
                width: 150
                height: list.height
                radius: Theme.rNormal
                color: current ? Theme.primaryContainer : area.containsMouse ? Theme.surface : "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8
                    IconImage {
                        Layout.alignment: Qt.AlignHCenter
                        implicitSize: 56
                        source: Icons.forApp(card.modelData.class)
                    }
                    BarText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: card.modelData.title
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        font.pixelSize: 11
                        color: card.current ? Theme.fgOnPrimaryContainer : Theme.fg
                    }
                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Workspace " + card.modelData.workspace.id
                        font.pixelSize: 10
                        color: card.current ? Theme.fgOnPrimaryContainer : Theme.outline
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { ShellState.switcherSteps = card.index; win.commit(); }
                }
            }
        }
    }
}
