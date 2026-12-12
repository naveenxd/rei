import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland

Pill {
    id: root
    readonly property string title: ToplevelManager.activeToplevel?.title ?? ""
    visible: title !== ""

    BarText {
        text: root.title
        elide: Text.ElideRight
        Layout.maximumWidth: 360
    }
}
