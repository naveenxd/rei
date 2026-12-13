import QtQuick
import QtQuick.Layouts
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

    ColumnLayout {
        id: col
        width: page.width - 8
        spacing: 16

        BarText {
            visible: page.title !== "" // a page may draw its own title row
            text: page.title
            font.pixelSize: 18
            font.bold: true
        }
    }
}
