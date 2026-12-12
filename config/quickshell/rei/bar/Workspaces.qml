import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.services

// Workspace strip: app icons of each occupied workspace (from Hyprland toplevels, no screencopy),
// a dot for empty ones; the active workspace is highlighted.
Pill {
    id: root
    // At least 5; grows to cover workspaces 6..10 while they are in use.
    readonly property int count: Math.max(5, active, ...Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0 && id <= 10))
    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1

    // Hyprland >= 0.57 dispatch takes Lua.
    function go(id: int) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    interactive: true
    padding: 4
    color: Theme.layer1
    onScrolled: steps => go(Math.max(1, Math.min(count, active - steps)))
    rowSpacing: 2

    Repeater {
        model: root.count

        Rectangle {
            id: cell
            required property int index
            readonly property int ws: index + 1
            readonly property bool isActive: root.active === ws
            readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === ws) ?? null
            // Distinct apps on this workspace, at most 3 icons.
            readonly property var apps: {
                const ids = (workspace?.toplevels.values ?? []).map(t => t.wayland?.appId ?? t.lastIpcObject?.class ?? "").filter(Boolean);
                return [...new Set(ids)].slice(0, 3);
            }

            implicitHeight: Theme.pillHeight - 4
            implicitWidth: Math.max(implicitHeight, icons.implicitWidth + 14)
            radius: height / 2
            color: isActive ? Theme.primaryContainer : hover.hovered ? Theme.surface : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

            HoverHandler { id: hover }

            Row {
                id: icons
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: cell.apps
                    IconImage {
                        required property string modelData
                        implicitSize: 16
                        source: Icons.forApp(modelData)
                    }
                }
                Rectangle {
                    visible: cell.apps.length === 0
                    width: 6
                    height: 6
                    radius: 3
                    color: cell.isActive ? Theme.fgOnPrimaryContainer : Theme.outline
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go(cell.ws)
            }
        }
    }
}
