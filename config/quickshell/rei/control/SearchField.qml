import QtQuick
import qs
import qs.bar

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: "Search"
    property int glyph: 0xf0349 // md-magnify
    property int textSize: Theme.fontSize
    // Every key press, before the input handles it; set event.accepted to consume.
    signal keyPressed(var event)

    implicitHeight: 36
    radius: Theme.rNormal
    color: Theme.surface

    BarText {
        id: icon
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        text: String.fromCodePoint(root.glyph)
        font.pixelSize: root.textSize + 2
        color: input.activeFocus ? Theme.primary : Theme.outline
    }
    TextInput {
        id: input
        anchors { left: icon.right; right: parent.right; leftMargin: 10; rightMargin: 14; verticalCenter: parent.verticalCenter }
        color: Theme.fg
        selectionColor: Theme.primary
        selectedTextColor: Theme.fgOnPrimary
        font.family: Theme.font
        font.pixelSize: root.textSize
        clip: true
        focus: true
        Keys.onPressed: event => root.keyPressed(event)
        BarText {
            visible: !input.text
            text: root.placeholder
            font.pixelSize: root.textSize
            color: Theme.fgVariant
        }
    }
}
