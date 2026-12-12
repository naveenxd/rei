import QtQuick
import qs

// Area graph of 0..1 samples, oldest left (Canvas: works on the software renderer).
Canvas {
    id: g
    property var values: []
    property int capacity: 40
    property color color: Theme.primary
    property real lineWidth: 1.5
    property bool showBaseline: true

    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const v = values, n = v.length, step = width / Math.max(1, capacity - 1);
        if (showBaseline) {
            ctx.strokeStyle = Theme.surfaceAlt;
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(0, height - 0.5);
            ctx.lineTo(width, height - 0.5);
            ctx.stroke();
        }
        if (n < 2) return;
        const x = i => width - (n - 1 - i) * step;
        const y = i => height - 1 - Math.max(0, Math.min(1, v[i])) * (height - 2);
        ctx.beginPath();
        ctx.moveTo(x(0), y(0));
        for (let i = 1; i < n; i++) ctx.lineTo(x(i), y(i));
        ctx.lineJoin = "round";
        ctx.lineWidth = lineWidth;
        ctx.strokeStyle = color;
        ctx.stroke();
        ctx.lineTo(x(n - 1), height);
        ctx.lineTo(x(0), height);
        ctx.closePath();
        ctx.fillStyle = Qt.alpha(color, 0.22);
        ctx.fill();
    }
}
