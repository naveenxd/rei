import QtQuick
import qs
import qs.bar

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: "Search"
    property int glyph: 0xf0349 // md-magnify
    property string symbol: "" // optional Tabler icon name; overrides glyph when set
    property color iconColor: Theme.outline
    property string badge: ""
    property int textSize: Theme.fontSize
    // Every key press, before the input handles it; set event.accepted to consume.
    signal keyPressed(var event)

    implicitHeight: 36
    radius: Theme.rNormal
    color: Theme.surface

    BarText {
        id: icon
        visible: !root.symbol
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        text: String.fromCodePoint(root.glyph)
        font.pixelSize: root.textSize + 2
        color: root.iconColor
    }
    Symbol {
        id: tablerIcon
        visible: !!root.symbol
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        icon: root.symbol
        font.pixelSize: root.textSize + 2
        color: root.iconColor
    }
    Rectangle {
        id: badgeBox
        visible: !!root.badge
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        implicitWidth: badgeLabel.implicitWidth + 14
        implicitHeight: 22
        radius: 6
        color: Theme.primaryContainer
        BarText {
            id: badgeLabel
            anchors.centerIn: parent
            text: root.badge
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: Theme.fgOnPrimaryContainer
        }
    }
    TextInput {
        id: input
        anchors {
            left: icon.right
            right: badgeBox.visible ? badgeBox.left : parent.right
            leftMargin: 10
            rightMargin: badgeBox.visible ? 10 : 14
            verticalCenter: parent.verticalCenter
        }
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
            color: Theme.outline
        }
    }
}
