import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Pill {
    visible: SystemTray.items.values.length > 0
    padding: 10

    Repeater {
        model: SystemTray.items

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
}
