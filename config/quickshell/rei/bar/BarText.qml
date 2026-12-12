import QtQuick
import qs

Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: Theme.anim } }
}
