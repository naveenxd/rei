import QtQuick
import QtQuick.Layouts
import qs

// Rounded bar segment. Children go into a centered row. Transparent on the bar surface;
// interactive pills highlight on hover.
// Emits clicked(mouse) and scrolled(steps): +1 per wheel notch up, -1 down.
Rectangle {
    id: root
    default property alias content: row.data
    property bool interactive: false
    property real padding: 12
    property alias rowSpacing: row.spacing
    readonly property alias hovered: hover.hovered
    signal clicked(var mouse)
    signal scrolled(int steps)

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + padding * 2
    radius: height / 2
    color: interactive && hover.hovered ? Theme.surfaceAlt : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.anim } }
    Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

    HoverHandler { id: hover }

    // Below the row, so child MouseAreas get events first.
    MouseArea {
        property real acc: 0
        anchors.fill: parent
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse)
        // Touchpads send many small deltas; emit one step per 120 units (one notch).
        onWheel: wheel => {
            acc += wheel.angleDelta.y;
            while (Math.abs(acc) >= 120) {
                const s = acc > 0 ? 1 : -1;
                acc -= s * 120;
                root.scrolled(s);
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 8
    }
}
