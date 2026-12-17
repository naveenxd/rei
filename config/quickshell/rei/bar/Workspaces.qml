import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.services

// Workspace strip: a fixed-width page of circles (Prefs.workspaceCount). When workspace N+1
// is focused, the strip switches cleanly to the next group (e.g. 1..5 -> 6..10) so it never
// collides with the centered clock.
Rectangle {
    id: root
    readonly property int count: Math.max(1, Prefs.workspaceCount)
    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int pageStart: Math.floor((Math.max(1, active) - 1) / count) * count + 1
    readonly property int slot: 26
    readonly property int gap: 4
    property real acc: 0

    // Hyprland >= 0.57 dispatch takes Lua.
    function go(id: int) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    implicitWidth: count * slot + (count - 1) * gap + 8
    implicitHeight: Theme.pillHeight + 2
    radius: height / 2
    color: Theme.layer1

    // Touchpads send many small deltas: one step per 120 units.
    WheelHandler {
        onWheel: event => {
            root.acc += event.angleDelta.y;
            while (Math.abs(root.acc) >= 120) {
                const s = root.acc > 0 ? 1 : -1;
                root.acc -= s * 120;
                root.go(Math.max(1, root.active - s));
            }
        }
    }

    Rectangle {
        id: highlight
        x: 4 + (root.active - root.pageStart) * (root.slot + root.gap)
        anchors.verticalCenter: parent.verticalCenter
        width: root.slot
        height: root.slot
        radius: root.slot / 2
        color: Theme.primary
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    }

    Row {
        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
        spacing: root.gap

        Repeater {
            model: root.count

            Item {
                id: ws
                required property int index
                readonly property int num: root.pageStart + index
                readonly property bool isActive: root.active === num
                readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === num) ?? null
                readonly property var toplevels: workspace?.toplevels.values ?? []
                // The focused window's app if it is here, else the first window's.
                readonly property string app: {
                    const t = toplevels.find(t => t.activated) ?? toplevels[0];
                    return t ? (t.wayland?.appId ?? t.lastIpcObject?.class ?? "") : "";
                }
                readonly property bool empty: toplevels.length === 0

                width: root.slot
                height: root.slot

                // Occupied: icon on a disc; on the active slot the disc shrinks, leaving a primary ring.
                Rectangle {
                    id: disc
                    anchors.centerIn: parent
                    visible: !ws.empty
                    width: ws.isActive ? root.slot - 6 : root.slot
                    height: width
                    radius: width / 2
                    color: ws.isActive ? Theme.barBg : hover.hovered ? Theme.outlineVariant : Theme.surfaceAlt
                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    // Force square app icons into a circle (border-mask works in software renderer).
                    Item {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        clip: true

                        IconImage {
                            anchors.fill: parent
                            implicitSize: 16
                            source: ws.app ? Icons.forApp(ws.app) : ""
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -6
                            radius: 14
                            color: "transparent"
                            border.width: 6
                            border.color: disc.color
                        }
                    }
                }
                // Empty: hover disc and number.
                Rectangle {
                    anchors.fill: parent
                    visible: ws.empty && !ws.isActive && hover.hovered
                    radius: width / 2
                    color: Theme.surface
                }
                BarText {
                    visible: ws.empty
                    anchors.centerIn: parent
                    text: ws.num
                    font.pixelSize: 11
                    font.weight: (ws.isActive) ? Font.DemiBold : Font.Normal
                    color: ws.isActive ? Theme.fgOnPrimary : Theme.outline
                }
                // More than one window: a small count badge.
                Rectangle {
                    visible: ws.toplevels.length > 1
                    anchors { right: parent.right; bottom: parent.bottom; rightMargin: -2; bottomMargin: -2 }
                    width: 13
                    height: 13
                    radius: 6.5
                    color: Theme.primaryContainer
                    border.width: 1.5
                    border.color: Theme.layer1 // cut-out edge against the disc
                    BarText {
                        anchors.centerIn: parent
                        text: ws.toplevels.length
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                        color: Theme.fgOnPrimaryContainer
                    }
                }
                // Urgent window.
                Rectangle {
                    visible: ws.workspace?.urgent ?? false
                    anchors { right: parent.right; top: parent.top }
                    width: 7
                    height: 7
                    radius: 3.5
                    color: Theme.error
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.go(ws.num) }
            }
        }
    }
}
