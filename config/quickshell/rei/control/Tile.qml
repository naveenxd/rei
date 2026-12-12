import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick-toggle tile for the Control Center grid.
Rectangle {
    id: t
    property int glyph: 0
    property string label: ""
    property string sub: ""
    property bool active: false
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 72
    radius: 18
    color: active ? Theme.primary : Theme.surface
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 16
        spacing: 2

        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: String.fromCodePoint(t.glyph)
            font.pixelSize: 20
            color: t.active ? Theme.fgOnPrimary : Theme.fg
        }
        BarText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: t.label
            font.pixelSize: 11
            font.bold: true
            elide: Text.ElideRight
            color: t.active ? Theme.fgOnPrimary : Theme.fg
        }
        BarText {
            Layout.fillWidth: true
            visible: t.sub !== ""
            horizontalAlignment: Text.AlignHCenter
            text: t.sub
            font.pixelSize: 10
            elide: Text.ElideRight
            color: t.active ? Theme.fgOnPrimary : Theme.outline
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: t.clicked()
    }
}
