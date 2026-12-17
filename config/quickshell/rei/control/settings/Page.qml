import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import qs
import qs.bar

// Scrollable settings page with a title; children stack vertically.
Flickable {
    id: page
    property string title
    property alias spacing: col.spacing
    default property alias content: col.data

    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight + 8
    boundsBehavior: Flickable.StopAtBounds

    QQC.ScrollBar.vertical: QQC.ScrollBar {
        policy: page.contentHeight > page.height ? QQC.ScrollBar.AsNeeded : QQC.ScrollBar.AlwaysOff
        width: 6
        contentItem: Rectangle {
            implicitWidth: 4
            radius: 2
            color: parent.pressed ? Theme.primary : parent.hovered ? Theme.fgVariant : Theme.surfaceAlt
        }
        background: Item {}
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: 16

        BarText {
            visible: page.title !== "" // a page may draw its own title row
            text: page.title
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
    }
}
