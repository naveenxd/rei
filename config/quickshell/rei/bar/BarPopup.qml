import QtQuick
import Quickshell
import qs

// Hover popup for a bar module: opens while `owner` (a Pill) or the popup is hovered and fades out
// when both are left. One bar popup at a time: opening one closes the previous at once.
// The window exists only while open or fading.
Item {
    id: root
    required property Item owner
    property Component content
    property bool inside: false
    // Opened by a click instead of hover (tray menu on a pinned icon): stays until the pointer
    // has been in the popup and left it, or 4 s pass without it coming in.
    property bool hold: false
    readonly property bool want: (owner.hovered ?? false) || inside || hold
    // Short grace so the pointer can cross the gap into the popup; skipped once another popup opens.
    readonly property bool open: want || (grace.running && ShellState.barPopup === root)
    property real progress: open ? 1 : 0
    Behavior on progress { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

    onWantChanged: want ? ShellState.barPopup = root : grace.restart()
    onInsideChanged: if (!inside) hold = false
    onHoldChanged: if (hold) holdTimeout.restart()
    Timer { id: grace; interval: 120 }
    Connections {
        target: ShellState
        function onBarPopupChanged() { if (ShellState.barPopup !== root) root.hold = false; }
    }
    Timer { id: holdTimeout; interval: 4000; onTriggered: if (!root.inside) root.hold = false }

    // Lives inside a Pill's row: hidden so the layout skips it (the popup is its own window).
    visible: false

    LazyLoader {
        active: root.progress > 0

        PopupWindow {
            visible: true
            color: "transparent"
            anchor.item: root.owner
            anchor.rect.x: (root.owner.width - width) / 2
            anchor.rect.y: root.owner.height + 8
            implicitWidth: box.implicitWidth + 16
            implicitHeight: box.implicitHeight + 18

            Rectangle {
                id: box
                x: 8
                y: 8 - (1 - root.progress) * 6
                Elevation { corner: box.radius }
                opacity: root.progress
                implicitWidth: loader.implicitWidth + 32
                implicitHeight: loader.implicitHeight + 32
                radius: Theme.rNormal
                color: Theme.bg
                border.width: 1
                border.color: Theme.hairline

                HoverHandler { onHoveredChanged: root.inside = hovered }

                Loader {
                    id: loader
                    anchors.centerIn: parent
                    sourceComponent: root.content
                }
            }
        }
    }
}
