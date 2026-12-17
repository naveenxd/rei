import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Segmented pill: options = [{ value, label, glyph? }].
Rectangle {
    id: seg
    property var options: []
    property var current
    signal selected(var value)

    implicitHeight: 36
    radius: height / 2
    color: Theme.layer1
    border.width: 1
    border.color: Theme.outlineVariant

    RowLayout {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 3

        Repeater {
            model: seg.options
            Rectangle {
                id: opt
                required property var modelData
                readonly property bool active: seg.current === modelData.value
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: height / 2
                color: active ? Theme.primary : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.anim } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    BarText {
                        visible: opt.modelData.glyph !== undefined
                        text: opt.modelData.glyph !== undefined ? String.fromCodePoint(opt.modelData.glyph) : ""
                        font.pixelSize: 14
                        color: opt.active ? Theme.fgOnPrimary : Theme.fg
                    }
                    Symbol { // Tabler name in `icon`
                        visible: opt.modelData.icon !== undefined
                        icon: opt.modelData.icon ?? ""
                        fill: opt.active
                        font.pixelSize: 18
                        color: opt.active ? Theme.fgOnPrimary : Theme.fg
                    }
                    BarText {
                        text: opt.modelData.label
                        font.pixelSize: 11
                        font.weight: (opt.active) ? Font.DemiBold : Font.Normal
                        color: opt.active ? Theme.fgOnPrimary : Theme.fgVariant
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.selected(opt.modelData.value)
                }
            }
        }
    }
}
