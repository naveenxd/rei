import QtQuick
import qs

// Phosphor icon by name (Icons.qml), e.g. Symbol { icon: "wifi-high"; fill: true }.
// Outline by default; `fill` switches to the filled set (used for "on" states).
Text {
    property string icon
    property bool fill: false
    text: Icons.glyph(icon)
    color: Theme.fg
    font.family: fill ? Icons.fillFamily : Icons.family
    font.pixelSize: 20
}
