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
    property string category: "All"
    readonly property var categories: ["All", ...new Set(binds.map(b => b.cat))]
    readonly property var shown: {
        const q = search.text.toLowerCase();
        return binds.filter(b => (category === "All" || b.cat === category)
            && (!q || (b.keys + " " + b.cat + " " + b.desc).toLowerCase().includes(q)));
    }

    spacing: 12

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/keybinds.lua"
        onLoaded: {
            const out = [];
            for (const line of text().split("\n")) {
                const m = line.match(/^\s*--\|\s*(.+?)\s*\|\s*(.+?)\s*$/);
                if (!m) continue;
                // "Category: Description"; lines without a category go under "Other".
                const c = m[2].match(/^([A-Za-z ]+):\s*(.+)$/);
                out.push({ keys: m[1], cat: c ? c[1] : "Other", desc: c ? c[2] : m[2] });
            }
            tab.binds = out;
        }
    }

    BarText {
        text: "Keybindings"
        font.pixelSize: 18
        font.bold: true
    }

    SearchField { id: search; Layout.fillWidth: true; placeholder: "Search keybindings" }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: tab.categories
            Rectangle {
                id: chip
                required property string modelData
                readonly property bool active: tab.category === modelData
                implicitWidth: chipText.implicitWidth + 24
                implicitHeight: 28
                radius: 14
                color: active ? Theme.primary : Theme.surface
                BarText {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData
                    font.pixelSize: 11
                    color: chip.active ? Theme.fgOnPrimary : Theme.fg
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tab.category = chip.modelData
                }
            }
        }
    }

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
