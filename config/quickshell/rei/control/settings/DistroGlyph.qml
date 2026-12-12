import QtQuick
import Quickshell.Io
import qs
import qs.bar

// Large distro logo (same mapping as bar/DistroLogo).
Rectangle {
    id: root
    property int glyph: 0xf31a
    property color ink: Theme.fgOnPrimaryContainer
    implicitWidth: 72
    implicitHeight: 72
    radius: 36
    color: Theme.primaryContainer

    FileView {
        path: "/etc/os-release"
        onLoaded: {
            const glyphs = { arch: 0xf303, cachyos: 0xf303, endeavouros: 0xf322, manjaro: 0xf312, debian: 0xf306,
                ubuntu: 0xf31b, fedora: 0xf30a, opensuse: 0xf314, gentoo: 0xf30d, nixos: 0xf313, void: 0xf32e };
            const get = k => (text().match(new RegExp("^" + k + "=\"?([^\"\\n]*)", "m")) ?? [])[1] ?? "";
            for (const id of [get("ID"), ...get("ID_LIKE").split(" ")])
                if (glyphs[id]) { root.glyph = glyphs[id]; return; }
        }
    }
    BarText {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        font.pixelSize: 36
        color: root.ink
    }
}
