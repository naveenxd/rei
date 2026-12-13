import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick toggle pill: icon bubble, label and state line; lit when on. With `more`, the right part opens a
// detail view (moreClicked) and only the icon toggles.
Rectangle {
    id: t
    property string icon   // Tabler name (IconFont.qml)
    property string label: ""
    property string status: ""
    property bool active: false
    property bool more: false
    signal clicked()
    signal moreClicked()

    Layout.fillWidth: true
    implicitHeight: 52
    radius: height / 2
    color: active ? Theme.primary : area.containsMouse ? Theme.surface : Theme.layer1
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
            color: t.active ? Theme.fgOnPrimary : Theme.surfaceAlt
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Symbol {
                anchors.centerIn: parent
                icon: t.icon
                fill: t.active
                font.pixelSize: 20
                color: t.active ? Theme.primary : Theme.fg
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
                textFormat: Text.PlainText // network and device names are not ours
                font.bold: true
                elide: Text.ElideRight
                color: t.active ? Theme.fgOnPrimary : Theme.fg
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: t.status
                font.pixelSize: 9
                elide: Text.ElideRight
                color: t.active ? Qt.alpha(Theme.fgOnPrimary, 0.65) : Theme.outline
            }
        }
        Symbol {
            visible: t.more
            icon: "chevron-right"
            font.pixelSize: 16
            color: t.active ? Theme.fgOnPrimary : Theme.fgVariant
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
