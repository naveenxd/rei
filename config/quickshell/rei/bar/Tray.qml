import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

// System tray. Pinned items sit in the bar; the rest open from an arrow on hover. Left click
// activates, middle click is the secondary action, right click opens the item's menu (drawn here,
// in the popup, with submenus) where items can also be pinned.
RowLayout {
    id: tray
    spacing: 2
    visible: SystemTray.items.values.length > 0

    // Pinned item ids, one per line, per user.
    property var pinned: []
    FileView {
        id: pinFile
        path: Quickshell.env("HOME") + "/.cache/rei/tray-pinned"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: tray.pinned = text().split("\n").filter(Boolean)
    }
    function isPinned(id) { return pinned.includes(id); }
    function togglePin(id) {
        pinned = isPinned(id) ? pinned.filter(p => p !== id) : [...pinned, id];
        pinFile.setText(pinned.join("\n") + "\n");
    }

    readonly property var unpinned: SystemTray.items.values.filter(i => !isPinned(i.id))

    // Menu shown in the popup: the item and the submenu path (menu handles).
    property var menuItem: null
    property var menuStack: []
    function openMenu(item, fromBar) {
        if (!item.hasMenu) return;
        menuItem = item;
        menuStack = [item.menu];
        if (fromBar) popup.hold = true;
    }
    function closeMenu() {
        menuItem = null;
        menuStack = [];
        popup.hold = false;
    }

    component TrayIcon: Rectangle {
        id: cell
        required property SystemTrayItem item
        property bool inBar: false
        readonly property string tip: item.tooltipTitle || item.title || item.id || ""
        implicitWidth: inBar ? 24 : 28
        implicitHeight: inBar ? 24 : 28
        radius: inBar ? 12 : Theme.rSmall - 2
        color: area.containsMouse ? Theme.surface : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: cell.inBar ? 15 : 16
            source: cell.item.icon
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) cell.item.secondaryActivate();
                else if (mouse.button === Qt.LeftButton && !cell.item.onlyMenu) cell.item.activate();
                else tray.openMenu(cell.item, cell.inBar);
            }
        }
        // Real Wayland popup tooltip so it renders outside the tray popup window.
        LazyLoader {
            active: !cell.inBar && area.containsMouse && cell.tip !== ""
            PopupWindow {
                visible: true
                color: "transparent"
                anchor.item: cell
                anchor.rect.x: (cell.width - width) / 2
                anchor.rect.y: cell.height + 8
                implicitWidth: tipBox.implicitWidth
                implicitHeight: tipBox.implicitHeight
                Rectangle {
                    id: tipBox
                    implicitWidth: tipText.implicitWidth + 14
                    implicitHeight: tipText.implicitHeight + 8
                    radius: Theme.rSmall - 2
                    color: Theme.bg
                    border.width: 1
                    border.color: Theme.outlineVariant
                    BarText {
                        id: tipText
                        anchors.centerIn: parent
                        text: cell.tip
                        font.pixelSize: 11
                    }
                }
            }
        }
        Loader {
            active: cell.inBar && cell.tip !== ""
            sourceComponent: BarPopup {
                owner: cell
                content: BarText { text: cell.tip; font.pixelSize: 11 }
            }
        }
    }

    Repeater {
        model: SystemTray.items.values.filter(i => tray.isPinned(i.id))
        TrayIcon {
            required property SystemTrayItem modelData
            item: modelData
            inBar: true
        }
    }

    Pill {
        id: arrow
        padding: 8
        color: hovered ? Theme.surface : "transparent"
        BarText {
            text: String.fromCodePoint(0xf0140) // md-chevron_down
            font.pixelSize: 16
            color: Theme.fgVariant
        }

        BarPopup {
            id: popup
            owner: arrow
            onOpenChanged: if (!open) tray.closeMenu()
            content: Loader {
                sourceComponent: tray.menuItem ? menuView : grid
            }
        }
    }

    Component {
        id: grid
        ColumnLayout {
            spacing: 6
            BarText {
                visible: tray.unpinned.length === 0
                text: "All items are pinned"
                color: Theme.fgVariant
                font.pixelSize: 11
            }
            GridLayout {
                columns: Math.max(1, Math.min(5, tray.unpinned.length))
                rowSpacing: 2
                columnSpacing: 2
                Repeater {
                    model: tray.unpinned
                    TrayIcon {
                        required property SystemTrayItem modelData
                        item: modelData
                    }
                }
            }
        }
    }

    Component {
        id: menuView
        ColumnLayout {
            id: menu
            spacing: 2
            width: 240
            readonly property var handle: tray.menuStack[tray.menuStack.length - 1] ?? null

            QsMenuOpener {
                id: opener
                menu: menu.handle
            }

            component Entry: Rectangle {
                id: e
                property string text
                property string icon
                property int glyph: 0
                property bool chevron: false
                property bool dim: false
                signal activated()
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.rSmall
                color: hit.containsMouse && !dim ? Theme.surface : "transparent"
                opacity: dim ? 0.45 : 1
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 10
                    BarText {
                        visible: e.glyph !== 0
                        text: e.glyph ? String.fromCodePoint(e.glyph) : ""
                        font.pixelSize: 15
                        color: Theme.primary
                    }
                    IconImage {
                        visible: e.icon !== "" && e.glyph === 0
                        implicitSize: 16
                        source: e.icon
                    }
                    BarText { text: e.text; Layout.fillWidth: true; elide: Text.ElideRight }
                    BarText {
                        visible: e.chevron
                        text: String.fromCodePoint(0xf0142) // md-chevron_right
                        color: Theme.fgVariant
                    }
                }
                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !e.dim
                    cursorShape: Qt.PointingHandCursor
                    onClicked: e.activated()
                }
            }

            // Header: back (in a submenu) or the item's name.
            Entry {
                visible: tray.menuStack.length > 1
                glyph: 0xf0141 // md-chevron_left
                text: "Back"
                onActivated: tray.menuStack = tray.menuStack.slice(0, -1)
            }
            BarText {
                visible: tray.menuStack.length === 1
                Layout.leftMargin: 10
                Layout.bottomMargin: 4
                Layout.fillWidth: true
                text: tray.menuItem?.tooltipTitle || tray.menuItem?.title || tray.menuItem?.id || ""
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Entry {
                visible: tray.menuStack.length === 1
                glyph: 0xf0403 // md-pin
                text: tray.isPinned(tray.menuItem?.id) ? "Unpin from bar" : "Pin to bar"
                onActivated: { tray.togglePin(tray.menuItem.id); tray.closeMenu(); }
            }
            Rectangle { Layout.fillWidth: true; Layout.margins: 4; implicitHeight: 1; color: Theme.outlineVariant }

            Repeater {
                model: opener.children
                Loader {
                    id: row
                    required property QsMenuEntry modelData
                    Layout.fillWidth: true
                    sourceComponent: modelData.isSeparator ? separator : entry
                    Component {
                        id: separator
                        Item { implicitHeight: 9; Rectangle { anchors.centerIn: parent; width: parent.width - 8; height: 1; color: Theme.outlineVariant } }
                    }
                    Component {
                        id: entry
                        Entry {
                            readonly property QsMenuEntry m: row.modelData
                            text: m.text.replace(/_(?!_)/g, "") // drop mnemonic markers
                            icon: m.icon
                            dim: !m.enabled
                            chevron: m.hasChildren
                            glyph: m.buttonType === QsMenuButtonType.CheckBox ? (m.checkState === Qt.Checked ? 0xf0c52 : 0xf0131) // md-checkbox_marked / blank_outline
                                 : m.buttonType === QsMenuButtonType.RadioButton ? (m.checkState === Qt.Checked ? 0xf043e : 0xf043d) // md-radiobox_marked / blank
                                 : 0
                            onActivated: {
                                if (m.hasChildren) { tray.menuStack = [...tray.menuStack, m]; return; }
                                m.triggered();
                                tray.closeMenu();
                            }
                        }
                    }
                }
            }
        }
    }
}
