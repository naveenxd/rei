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

    implicitHeight: 20

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.surfaceAlt

        Rectangle {
            width: s.frac * parent.width
            height: parent.height
            radius: 3
            color: Theme.primary
        }
    }

    Rectangle {
        x: s.frac * (s.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: grabArea.pressed ? 18 : 16
        height: width
        radius: width / 2
        color: Theme.primary
        Behavior on width { NumberAnimation { duration: Theme.anim } }
    }

    MouseArea {
        id: grabArea
        anchors.fill: parent
        // Taller grab zone than the 6px track, so a miss by a few pixels still drags. No
        // horizontal margin: mouse.x must map to the track width in emitAt().
        anchors.topMargin: -6
        anchors.bottomMargin: -6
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
