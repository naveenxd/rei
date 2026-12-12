import QtQuick
import qs

// Material Symbols Rounded icon by name (ligature), e.g. Symbol { icon: "wifi"; fill: true }.
// Font: ttf-material-symbols-variable. Filled when `fill`, the weight follows `weight`.
Text {
    property string icon
    property bool fill: false
    property int weight: 500
    text: icon
    color: Theme.fg
    font.family: "Material Symbols Rounded"
    font.pixelSize: 20
    font.variableAxes: ({ "FILL": fill ? 1 : 0, "wght": weight, "opsz": 24 })
    renderType: Text.NativeRendering
}
