import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Active window: app icon + truncated title.
Pill {
    id: root
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string title: toplevel?.title ?? ""
    readonly property string iconSource: {
        // DesktopEntries loads asynchronously; touching the list re-runs this once it is ready.
        if (!toplevel || DesktopEntries.applications.values.length === 0) return "";
        const icon = DesktopEntries.heuristicLookup(toplevel.appId)?.icon ?? toplevel.appId;
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true);
    }
    visible: title !== ""

    IconImage {
        visible: root.iconSource !== ""
        source: root.iconSource
        implicitSize: 16
    }
    BarText {
        text: root.title
        elide: Text.ElideRight
        Layout.maximumWidth: 420
    }
}
