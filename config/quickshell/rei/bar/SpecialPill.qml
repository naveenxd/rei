import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs

// Scratchpad (special:special) pill in the bar: appears when a window is tucked away,
// highlights in Theme.primary while the special workspace is open, click to toggle.
Pill {
    id: root
    readonly property var ws: Hyprland.workspaces.values.find(w => w.name === "special:special") ?? null
    readonly property int count: ws?.toplevels.values.length ?? 0
    readonly property bool open: (Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") === "special:special"

    visible: count > 0 || open
    interactive: true
    padding: 9
    rowSpacing: 5
    color: open ? Theme.primary : hovered ? Theme.surface : Theme.layer1
    onClicked: Hyprland.dispatch('hl.dsp.workspace.toggle_special("special")')

    Symbol {
        Layout.alignment: Qt.AlignVCenter
        icon: "stack-2"
        font.pixelSize: 14
        color: root.open ? Theme.fgOnPrimary : Theme.primary
    }
    BarText {
        Layout.alignment: Qt.AlignVCenter
        visible: root.count > 1
        text: root.count
        font.pixelSize: 11
        font.weight: Font.DemiBold
        color: root.open ? Theme.fgOnPrimary : Theme.fg
    }
}
