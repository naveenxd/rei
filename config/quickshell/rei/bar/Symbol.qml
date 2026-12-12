import QtQuick
import qs

// Tabler icon by name (IconFont.qml), e.g. Symbol { icon: "wifi"; fill: true }.
// Outline by default; `fill` uses the filled variant where Tabler has one.
Text {
    property string icon
    property bool fill: false
    readonly property bool filled: fill && IconFont.hasFilled(icon)
    text: IconFont.glyph(icon, fill)
    color: Theme.fg
    font.family: filled ? IconFont.filledFamily : IconFont.family
    font.pixelSize: 20
}
