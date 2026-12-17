import QtQuick
import Quickshell
import qs
import qs.bar

// Round profile picture: ~/.cache/rei/avatar.png, pre-cut to a circle by scripts/avatar-set.sh
// (no masking in the software renderer). Falls back to the name's initial.
Rectangle {
    id: av
    property int size: 40
    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: Theme.primaryContainer

    BarText {
        anchors.centerIn: parent
        visible: img.status !== Image.Ready
        text: (Prefs.displayName || Quickshell.env("USER")).charAt(0).toUpperCase()
        font.pixelSize: av.size * 0.42
        font.weight: Font.DemiBold
        color: Theme.fgOnPrimaryContainer
    }
    Image {
        id: img
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/.cache/rei/avatar.png?v=" + Prefs.avatarVersion
        sourceSize: Qt.size(av.size * 2, av.size * 2)
        cache: false
        asynchronous: true
        smooth: true
    }
}
