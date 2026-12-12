pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keybinds parsed from `--| KEYS | Category: Description` lines in ~/.config/hypr/keybinds.lua.
// Each entry: { keys, cat, desc, line, editable } (line: 0-based index of the comment line;
// editable: the next line is a single hl.bind, which scripts/keybind-set.sh can rewrite).
Singleton {
    id: root
    readonly property string file: Quickshell.env("HOME") + "/.config/hypr/keybinds.lua"
    property var binds: []
    readonly property var categories: [...new Set(binds.map(b => b.cat))]

    function parse(text: string): var {
        const out = [];
        const lines = text.split("\n");
        lines.forEach((line, i) => {
            const m = line.match(/^\s*--\|\s*(.+?)\s*\|\s*(.+?)\s*$/);
            if (!m) return;
            // "Category: Description"; lines without a category go under "Other".
            const c = m[2].match(/^([A-Za-z ]+):\s*(.+)$/);
            out.push({ keys: m[1], cat: c ? c[1] : "Other", desc: c ? c[2] : m[2], line: i,
                // Composite entries ("SUPER (tap)", "1..0", "A / B") cover several binds: read-only.
                editable: /^hl\.bind\("[^"]+"/.test(lines[i + 1] ?? "") && !/[()]|\.\.| \/ |, /.test(m[1]) });
        });
        return out;
    }

    FileView {
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.binds = root.parse(text())
    }
}
