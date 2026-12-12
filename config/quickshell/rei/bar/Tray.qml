import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

// System tray, collapsed behind a chevron by default.
Pill {
    id: root
    property bool expanded: false

    visible: SystemTray.items.values.length > 0
    padding: 8

    Repeater {
        model: root.expanded ? SystemTray.items : null

        IconImage {
            id: icon
            required property SystemTrayItem modelData
            implicitSize: 16
            source: modelData.icon

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const item = icon.modelData;
                    if (mouse.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else if (mouse.button === Qt.LeftButton && !item.onlyMenu) {
                        item.activate();
                    } else if (item.hasMenu) {
                        const p = icon.mapToItem(null, 0, icon.height + 10);
                        item.display(icon.QsWindow.window, p.x, p.y);
                    }
                }
            }
        }
    }

    BarText {
        text: String.fromCodePoint(root.expanded ? 0xf0142 : 0xf0141) // md-chevron_right / left
        font.pixelSize: 16
        color: Theme.fgVariant
        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }
}
