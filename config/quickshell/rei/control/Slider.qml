import QtQuick
import qs

// Controlled slider: the owner binds `value` and writes it back in onMoved.
Item {
    id: s
    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0
    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
    signal moved(real value)
    signal released()

    function emitAt(x: real) {
        let v = from + (to - from) * Math.max(0, Math.min(1, x / width));
        if (stepSize > 0) v = Math.round(v / stepSize) * stepSize;
        s.moved(v);
    }

    implicitHeight: 28
    property real position: frac * (width - 6)
    Behavior on position {
        enabled: !grabArea.pressed
        NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: s.position + 10
        width: Math.max(0, s.width - x)
        height: 7
        radius: 3.5
        color: Theme.surfaceAlt
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, s.position - 4)
        height: 7
        radius: 3.5
        color: Theme.primary
    }

    Rectangle {
        x: s.position
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: grabArea.pressed ? 28 : grabArea.containsMouse ? 24 : 20
        radius: 3
        color: Theme.primary
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: grabArea
        anchors.fill: parent
        // Taller grab zone than the 6px track, so a miss by a few pixels still drags. No
        // horizontal margin: mouse.x must map to the track width in emitAt().
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => s.emitAt(mouse.x)
        onPositionChanged: mouse => { if (pressed) s.emitAt(mouse.x); }
        onReleased: s.released()
        onWheel: wheel => {
            const step = s.stepSize > 0 ? s.stepSize : (s.to - s.from) / 20;
            s.moved(Math.max(s.from, Math.min(s.to, s.value + (wheel.angleDelta.y > 0 ? step : -step))));
            s.released();
        }
    }
}
