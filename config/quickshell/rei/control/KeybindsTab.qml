import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar

// Cheat sheet from `--| KEYS | Description` comments in keybinds.lua.
ColumnLayout {
    id: tab
    property var binds: []
    readonly property var shown: {
        const q = search.text.toLowerCase();
        return q ? binds.filter(b => (b.keys + " " + b.desc).toLowerCase().includes(q)) : binds;
    }

    spacing: 12

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/keybinds.lua"
        onLoaded: {
            const out = [];
            for (const line of text().split("\n")) {
                const m = line.match(/^\s*--\|\s*(.+?)\s*\|\s*(.+?)\s*$/);
                if (m) out.push({ keys: m[1], desc: m[2] });
            }
            tab.binds = out;
        }
    }

    SearchField { id: search; Layout.fillWidth: true; placeholder: "Search keybindings" }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: tab.shown

        delegate: RowLayout {
            id: row
            required property var modelData
            width: ListView.view.width
            spacing: 16

            Rectangle {
                Layout.preferredWidth: 240
                implicitHeight: 30
                radius: 15
                color: Theme.surface
                BarText {
                    anchors.centerIn: parent
                    text: row.modelData.keys
                    font.bold: true
                    font.pixelSize: 11
                }
            }
            BarText {
                Layout.fillWidth: true
                text: row.modelData.desc
                elide: Text.ElideRight
            }
        }
    }
}
