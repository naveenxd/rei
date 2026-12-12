import QtQuick
import qs

Rectangle {
    id: sw
    property bool checked: false
    signal toggled()

    implicitWidth: 44
    implicitHeight: 24
    radius: Theme.rSmall
    color: checked ? Theme.primary : Theme.surfaceAlt
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    Rectangle {
        width: 18
        height: 18
        radius: 9
        anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? sw.width - width - 3 : 3
        color: sw.checked ? Theme.fgOnPrimary : Theme.fg
        Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
