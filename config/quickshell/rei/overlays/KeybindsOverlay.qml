import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar
import qs.control
import qs.services

// Super + / cheat sheet: category cards packed into balanced columns (bento/masonry), sized to fit.
PanelWindow {
    id: win
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var shown: Keybinds.binds.filter(b => !query || (b.keys + " " + b.cat + " " + b.desc).toLowerCase().includes(query))
    readonly property var glyphs: ({
        Shell: 0xf0379, Utilities: 0xf1064, Media: 0xf075a, Screen: 0xf00e0, Window: 0xf05b0,
        Workspace: 0xf0570, Session: 0xf0425, App: 0xf003b, Other: 0xf030c
    })

    // Masonry: cards go into the shortest column (tallest first), so every card shows all its binds.
    // Heights are estimated in px: 23 per bind row, 58 for a card's header and padding, 10 between cards.
    function pack(n: int, binds: var): var {
        const cats = Keybinds.categories.map(c => ({ cat: c, binds: binds.filter(b => b.cat === c) }))
            .filter(t => t.binds.length > 0)
            .sort((a, b) => b.binds.length - a.binds.length);
        const cols = Array.from({ length: n }, () => ({ h: 0, cards: [] }));
        for (const t of cats) {
            const col = cols.reduce((m, c) => c.h < m.h ? c : m);
            col.cards.push(t);
            col.h += t.binds.length * 23 + 58 + 10;
        }
        return cols;
    }
    readonly property real maxW: (screen?.width ?? 1920) * 0.94
    readonly property real goodGridH: (screen?.height ?? 1080) * 0.6
    // Fewest columns (3..5) that keep the grid under 60% of the screen; else as many as fit, and
    // past the screen height the grid scrolls as a whole.
    readonly property int columns: {
        const most = Math.max(3, Math.min(5, Math.floor(maxW / 330)));
        for (let n = 3; n < most; n++)
            if (Math.max(...pack(n, Keybinds.binds).map(c => c.h)) <= goodGridH) return n;
        return most;
    }
    readonly property var columnsData: pack(columns, shown).map(c => c.cards)

    function close() { ShellState.keybindsOpen = false; }

    // Fits the content; while searching it keeps its size so the window does not jump.
    property real fitHeight: 0
    readonly property real contentHeight: grid.implicitHeight + 90
    onContentHeightChanged: if (!query) fitHeight = contentHeight
    implicitWidth: Math.min(maxW, columns * 340 + 36)
    implicitHeight: Math.min((screen?.height ?? 1080) * 0.94, Math.max(fitHeight, 200))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-keybinds"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: !ShellState.takingScreenshot
        windows: [win]
        onCleared: if (!ShellState.takingScreenshot) win.close()
    }
    // Esc closes from anywhere in the window, as in Settings.
    Shortcut { sequence: "Escape"; onActivated: win.close() }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                BarText {
                    text: String.fromCodePoint(0xf030c) + "  Keybindings"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }
                SearchField {
                    id: search
                    Layout.fillWidth: true
                    placeholder: "Search keybindings"
                }
                BarText {
                    text: "Edit in Settings"
                    color: Theme.primary
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { win.close(); ShellState.openSettings(5); }
                    }
                }
                BarText {
                    text: "Esc"
                    color: Theme.outline
                    font.pixelSize: 11
                }
            }

            BarText {
                visible: win.shown.length === 0
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 20
                text: "No keybindings match"
                color: Theme.outline
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: grid.implicitHeight
                interactive: contentHeight > height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                RowLayout {
                    id: grid
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: win.columnsData

                        ColumnLayout {
                            id: column
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: 10

                            Repeater {
                                model: column.modelData

                                Rectangle {
                                    id: tile
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: content.implicitHeight + 24
                                    radius: Theme.rNormal
                                    color: Theme.layer1
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.outlineVariant, 0.5)

                                    ColumnLayout {
                                        id: content
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                                        spacing: 5

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Layout.bottomMargin: 3
                                            spacing: 8
                                            Rectangle {
                                                implicitWidth: 26
                                                implicitHeight: 26
                                                radius: 8
                                                color: Theme.primaryContainer
                                                BarText {
                                                    anchors.centerIn: parent
                                                    text: String.fromCodePoint(win.glyphs[tile.modelData.cat] ?? 0xf030c)
                                                    font.pixelSize: 14
                                                    color: Theme.fgOnPrimaryContainer
                                                }
                                            }
                                            BarText {
                                                Layout.fillWidth: true
                                                text: tile.modelData.cat
                                                font.weight: Font.DemiBold
                                                font.pixelSize: 13
                                            }
                                            BarText {
                                                text: tile.modelData.binds.length
                                                font.pixelSize: 10
                                                color: Theme.outline
                                            }
                                        }

                                        Repeater {
                                            model: tile.modelData.binds
                                            RowLayout {
                                                id: row
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 10
                                                KeyChips { keys: row.modelData.keys; Layout.preferredWidth: 150 }
                                                BarText {
                                                    Layout.fillWidth: true
                                                    text: row.modelData.desc
                                                    elide: Text.ElideRight
                                                    font.pixelSize: 11
                                                    color: Theme.fgVariant
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
