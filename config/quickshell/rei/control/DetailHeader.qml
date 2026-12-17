import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Back arrow + title + optional switch, for Control Center detail views.
RowLayout {
    id: h
    property string title
    property bool checked
    property bool showSwitch: true
    property bool busy: false
    signal back()
    signal toggled()

    Layout.fillWidth: true
    spacing: 10

    Rectangle {
        implicitWidth: 34
        implicitHeight: 34
        radius: 17
        color: backArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant
        BarText { anchors.centerIn: parent; text: String.fromCodePoint(0xf004d); font.pixelSize: 15; color: Theme.fgVariant } // md-arrow_left
        MouseArea {
            id: backArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: h.back()
        }
    }
    BarText {
        Layout.fillWidth: true
        text: h.title
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    BarText {
        visible: h.busy
        text: "Scanning…"
        font.pixelSize: 10
        color: Theme.outline
    }
    Switch {
        visible: h.showSwitch
        checked: h.checked
        onToggled: h.toggled()
    }
}
