import QtQuick
import Quickshell.Io
import qs

// Distro logo from /etc/os-release (ID, then ID_LIKE); click opens the app launcher.
Pill {
    id: root
    // Nerd Font linux logos.
    readonly property var glyphs: ({
        arch: 0xf303, cachyos: 0xf303, endeavouros: 0xf322, manjaro: 0xf312, garuda: 0xf337,
        debian: 0xf306, ubuntu: 0xf31b, linuxmint: 0xf30e, pop: 0xf32a, fedora: 0xf30a,
        opensuse: 0xf314, "opensuse-tumbleweed": 0xf314, gentoo: 0xf30d, nixos: 0xf313, void: 0xf32e, alpine: 0xf300
    })
    property int glyph: 0xf31a // tux

    interactive: true
    padding: 10
    onClicked: ShellState.toggleLauncher("apps")

    FileView {
        path: "/etc/os-release"
        blockLoading: true // a tiny file; async drew the fallback logo first, then swapped
        onLoaded: {
            const get = k => (text().match(new RegExp("^" + k + "=\"?([^\"\\n]*)", "m")) ?? [])[1] ?? "";
            for (const id of [get("ID"), ...get("ID_LIKE").split(" ")])
                if (root.glyphs[id]) { root.glyph = root.glyphs[id]; return; }
        }
    }

    BarText {
        text: String.fromCodePoint(root.glyph)
        font.pixelSize: 18
        color: Theme.primary
    }
}
