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

// Alt+Tab across all workspaces, most recently used first. Each card maps its workspace from window
// geometry (no screencopy: it needs the GL renderer, which rei avoids for ~80 MB). Alt+Tab and the
// Alt key itself are global shortcuts (keybinds.lua): Tab steps, releasing Alt picks. While open it
// takes the keyboard for Escape (cancel), arrows and Enter.
PanelWindow {
    id: win
    property var clients: []
    property var allClients: []
    property var monitors: ({})
    readonly property int index: clients.length ? ((ShellState.switcherSteps % clients.length) + clients.length) % clients.length : 0

    // Alt may be released before this window or its client list has loaded: commit when both are ready.
    readonly property bool wantCommit: ShellState.switcherCommitPending && clients.length > 0
    onWantCommitChanged: if (wantCommit) Qt.callLater(commit)

    function close() { ShellState.closeSwitcher(); }
    function commit() {
        const c = clients[index];
        if (c) ShellState.switcherFocus(c.address);
        else close();
    }

    readonly property int cardW: 236
    implicitWidth: Math.min((screen?.width ?? 1920) - 80, Math.max(1, clients.length) * (cardW + 10) + 30)
    implicitHeight: 250
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-switcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Process {
        running: true
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = JSON.parse(text || "[]").filter(c => c.mapped && c.workspace.id > 0);
                win.allClients = all;
                const list = all.slice().sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                if (list.length < 2) { win.close(); return; }
                win.clients = list;
            }
        }
    }

    Process {
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const mon of JSON.parse(text || "[]")) m[mon.id] = mon;
                win.monitors = m;
            }
        }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Escape: win.close(); break;
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: win.commit(); break;
            case Qt.Key_Right: case Qt.Key_Tab: ShellState.switcherSteps++; break;
            case Qt.Key_Left: case Qt.Key_Backtab: ShellState.switcherSteps--; break;
            default: return;
            }
            event.accepted = true;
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
                readonly property var mon: win.monitors[modelData.monitor] ?? { x: 0, y: 0, width: 1920, height: 1080, scale: 1 }
                width: win.cardW
                height: list.height
                radius: Theme.rNormal
                color: current ? Theme.layer1 : area.containsMouse ? Theme.layer1 : "transparent"
                border.width: current ? 2 : 0
                border.color: Theme.primary

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    // Workspace map: every window of this card's workspace, this one highlighted.
                    Rectangle {
                        id: map
                        readonly property real sx: width / (card.mon.width / card.mon.scale)
                        readonly property real sy: height / (card.mon.height / card.mon.scale)
                        Layout.fillWidth: true
                        Layout.preferredHeight: width * 9 / 16
                        radius: Theme.rSmall
                        color: Theme.barBg
                        border.width: 1
                        border.color: Theme.outlineVariant
                        clip: true

                        Repeater {
                            model: win.allClients.filter(c => c.workspace.id === card.modelData.workspace.id)
                            Rectangle {
                                id: w
                                required property var modelData
                                readonly property bool self: modelData.address === card.modelData.address
                                x: (modelData.at[0] - card.mon.x) * map.sx
                                y: (modelData.at[1] - card.mon.y) * map.sy
                                width: Math.max(8, modelData.size[0] * map.sx)
                                height: Math.max(8, modelData.size[1] * map.sy)
                                z: self ? 1 : 0
                                radius: 5
                                color: self ? Theme.primaryContainer : Theme.surface
                                border.width: 1
                                border.color: self ? Theme.primary : Theme.outlineVariant
                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: Math.min(28, Math.min(parent.width, parent.height) * 0.6)
                                    source: Icons.forApp(w.modelData.class)
                                    opacity: w.self ? 1 : 0.6
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Item {
                            implicitWidth: 22
                            implicitHeight: 22
                            clip: true
                            IconImage {
                                anchors.fill: parent
                                implicitSize: 22
                                source: Icons.forApp(card.modelData.class)
                            }
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -6
                                radius: 17
                                color: "transparent"
                                border.width: 6
                                border.color: card.color
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            BarText {
                                Layout.fillWidth: true
                                text: card.modelData.title || card.modelData.class
                                elide: Text.ElideRight
                                font.weight: (card.current) ? Font.DemiBold : Font.Normal
                            }
                            BarText {
                                Layout.fillWidth: true
                                text: card.modelData.class
                                elide: Text.ElideRight
                                font.pixelSize: 10
                                color: Theme.fgVariant
                            }
                        }
                        Rectangle {
                            implicitWidth: wsText.implicitWidth + 14
                            implicitHeight: 20
                            radius: 10
                            color: card.current ? Theme.primary : Theme.surface
                            BarText {
                                id: wsText
                                anchors.centerIn: parent
                                text: card.modelData.workspace.id
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: card.current ? Theme.fgOnPrimary : Theme.fg
                            }
                        }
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
