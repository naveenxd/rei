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
    property bool more: false // shows a chevron that emits moreClicked (e.g. open a manager app)
    signal clicked()
    signal moreClicked()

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

    BarText {
        visible: t.more
        anchors { top: parent.top; right: parent.right; margins: 6 }
        text: String.fromCodePoint(0xf0142) // md-chevron_right
        font.pixelSize: 16
        color: t.active ? Theme.fgOnPrimary : Theme.outline

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: t.moreClicked()
        }
    }
}
