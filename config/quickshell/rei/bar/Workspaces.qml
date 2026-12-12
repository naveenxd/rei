import QtQuick
import Quickshell.Hyprland
import qs

Pill {
    id: root
    // At least 5 dots; grows to cover workspaces 6..10 while they are in use.
    readonly property int count: Math.max(5, active, ...Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0 && id <= 10))
    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1

    // Hyprland >= 0.57 dispatch takes Lua.
    function go(id: int) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    interactive: true
    padding: 10
    onScrolled: steps => go(Math.max(1, Math.min(count, active - steps)))

    Repeater {
        model: root.count

        Rectangle {
            id: dot
            required property int index
            readonly property int ws: index + 1
            readonly property bool isActive: root.active === ws
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === ws)

            implicitWidth: isActive ? 28 : 10
            implicitHeight: 10
            radius: 5
            color: isActive ? Theme.primary : occupied ? Theme.fg : Theme.surfaceAlt
            opacity: isActive || !occupied ? 1 : 0.6
            Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.anim } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go(dot.ws)
            }
        }
    }
}
