import QtQuick
import QtQuick.Layouts
import qs

// Grouped settings block: rounded layer with padded rows.
Rectangle {
    default property alias content: col.data
    property alias spacing: col.spacing
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 32
    radius: Theme.rNormal
    color: Theme.layer1
    border.width: 1
    border.color: Theme.outlineVariant

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 12
    }
}
