import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick toggle (end-4 style), one line: icon bubble and label; color shows state. With `more`, the right part opens a
// detail view (moreClicked) and only the icon toggles.
Rectangle {
    id: t
    property string icon   // Tabler name (IconFont.qml)
    property string label: ""
    property bool active: false
    property bool more: false
    signal clicked()
    signal moreClicked()

    Layout.fillWidth: true
    implicitHeight: 52
    radius: Theme.rNormal
    color: active ? Theme.primaryContainer : area.containsMouse ? Theme.surfaceAlt : Theme.surface
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: 17
            color: t.active ? Theme.primary : Theme.surfaceAlt
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Symbol {
                anchors.centerIn: parent
                icon: t.icon
                fill: t.active
                font.pixelSize: 20
                color: t.active ? Theme.fgOnPrimary : Theme.fg
            }
            MouseArea {
                visible: t.more
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: t.clicked()
            }
        }
        BarText {
            Layout.fillWidth: true
            text: t.label
            font.bold: true
            elide: Text.ElideRight
            color: t.active ? Theme.fgOnPrimaryContainer : Theme.fg
        }
        Symbol {
            visible: t.more
            icon: "chevron-right"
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
