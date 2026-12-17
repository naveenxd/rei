import QtQuick
import qs
import qs.bar

// "SUPER + SHIFT + S" as key caps.
Flow {
    id: root
    property string keys
    spacing: 3

    Repeater {
        model: root.keys.split(/\s*\+\s*/)
        Rectangle {
            required property string modelData
            width: label.implicitWidth + 12
            height: 22
            radius: 7
            color: Theme.surface
            border.width: 1
            border.color: Theme.outlineVariant
            BarText {
                id: label
                anchors.centerIn: parent
                text: parent.modelData
                font.family: Theme.mono
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
    }
}
