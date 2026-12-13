import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.notifs

Rectangle {
    id: item
    required property var modelData

    width: ListView.view.width
    implicitHeight: col.implicitHeight + 20
    radius: Theme.rSmall
    color: Theme.surface

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; rightMargin: 34 }
        spacing: 2
        BarText {
            Layout.fillWidth: true
            text: item.modelData.appName + "  ·  " + Qt.formatTime(item.modelData.time, "hh:mm")
            color: Theme.outline
            font.pixelSize: 10
            elide: Text.ElideRight
        }
        BarText {
            Layout.fillWidth: true
            text: item.modelData.summary
            font.bold: true
            elide: Text.ElideRight
        }
        BarText {
            Layout.fillWidth: true
            visible: text !== ""
            text: item.modelData.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 11
        }
    }

    BarText {
        anchors { top: parent.top; right: parent.right; margins: 10 }
        text: String.fromCodePoint(0xf0156) // md-close
        color: Theme.outline
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: NotificationManager.removeFromHistory(item.modelData.id)
        }
    }
}
