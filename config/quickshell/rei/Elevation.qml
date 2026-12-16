import QtQuick

// Concentric low-alpha shadows work on the software scene graph.
Item {
    id: shadow
    required property real corner
    property int spread: 8
    anchors.fill: parent
    z: -1
    Repeater {
        model: shadow.spread
        Rectangle {
            required property int index
            x: -index
            y: 2 - index * 0.65
            width: shadow.width + 2 * index
            height: shadow.height + 2 * index
            radius: shadow.corner + index
            color: Qt.rgba(0, 0, 0, 0.055 * (1 - index / shadow.spread))
        }
    }
}
