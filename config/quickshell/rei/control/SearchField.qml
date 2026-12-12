import QtQuick
import qs
import qs.bar

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: "Search"

    implicitHeight: 36
    radius: 18
    color: Theme.surface

    BarText {
        id: icon
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        text: String.fromCodePoint(0xf0349) // md-magnify
        color: Theme.outline
    }
    TextInput {
        id: input
        anchors { left: icon.right; right: parent.right; leftMargin: 10; rightMargin: 14; verticalCenter: parent.verticalCenter }
        color: Theme.fg
        selectionColor: Theme.primary
        selectedTextColor: Theme.fgOnPrimary
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        clip: true
        focus: true
        BarText {
            visible: !input.text
            text: root.placeholder
            color: Theme.outline
        }
    }
}
