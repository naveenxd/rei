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
        implicitWidth: 32
        implicitHeight: 32
        radius: 16
        color: backArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        BarText { anchors.centerIn: parent; text: String.fromCodePoint(0xf004d); font.pixelSize: 16 } // md-arrow_left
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
        font.pixelSize: 15
        font.bold: true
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
