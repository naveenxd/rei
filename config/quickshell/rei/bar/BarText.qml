import QtQuick
import qs

Text {
    color: Theme.fg
    // Use the icon face only for standalone private-use glyphs.
    readonly property int firstGlyph: text.codePointAt(0) || 0
    font.family: (text.length === 1 && firstGlyph >= 0xe000 && firstGlyph <= 0xf8ff)
        || (text.length === 2 && firstGlyph >= 0xf0000) ? Theme.symbols : Theme.font
    font.variableAxes: ({ "ROND": 42 })
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: Theme.anim } }
}
