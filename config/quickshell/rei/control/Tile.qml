import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick toggle (end-4 style): icon bubble, label and state. With `more`, the right part opens a
// detail view (moreClicked) and only the icon toggles.
Rectangle {
    id: t
    property int glyph: 0
    property string label: ""
    property string sub: ""
    property bool active: false
    property bool more: false
    signal clicked()
    signal moreClicked()

    Layout.fillWidth: true
    implicitHeight: 60
    radius: Theme.rNormal
    color: active ? Theme.primaryContainer : area.containsMouse ? Theme.surfaceAlt : Theme.surface
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: t.active ? Theme.primary : Theme.surfaceAlt
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            BarText {
                anchors.centerIn: parent
                text: String.fromCodePoint(t.glyph)
                font.pixelSize: 18
                color: t.active ? Theme.fgOnPrimary : Theme.fg
            }
            MouseArea {
                visible: t.more
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: t.clicked()
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            BarText {
                Layout.fillWidth: true
                text: t.label
                font.bold: true
                elide: Text.ElideRight
                color: t.active ? Theme.fgOnPrimaryContainer : Theme.fg
            }
            BarText {
                Layout.fillWidth: true
                visible: t.sub !== ""
                text: t.sub
                font.pixelSize: 10
                elide: Text.ElideRight
                color: t.active ? Theme.fgOnPrimaryContainer : Theme.fgVariant
            }
        }
        BarText {
            visible: t.more
            text: String.fromCodePoint(0xf0142) // md-chevron_right
            font.pixelSize: 16
            color: t.active ? Theme.fgOnPrimaryContainer : Theme.fgVariant
        }
    }

    // Under the icon's MouseArea: whole tile toggles, or opens the detail view with `more`.
    MouseArea {
        id: area
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: t.more ? t.moreClicked() : t.clicked()
    }
}
