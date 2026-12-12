pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keybinds parsed from `--| KEYS | Category: Description` lines in ~/.config/hypr/keybinds.lua,
// with this user's rebinds (~/.config/rei/keybinds.lua) applied.
// Each entry: { keys, cat, desc, line, editable } (line: 0-based index of the comment line;
// editable: the next line is a single hl.bind, which scripts/keybind-set.sh can rewrite).
Singleton {
    id: root
    readonly property string file: Quickshell.env("HOME") + "/.config/hypr/keybinds.lua"
    property string defaultsText: ""
    property var rebinds: ({}) // "DEFAULT KEYS" -> "NEW KEYS"
    readonly property var binds: parse(defaultsText, rebinds)
    readonly property var categories: [...new Set(binds.map(b => b.cat))]

    function parse(text: string, rebinds: var): var {
        const out = [];
        const lines = text.split("\n");
        lines.forEach((line, i) => {
            const m = line.match(/^\s*--\|\s*(.+?)\s*\|\s*(.+?)\s*$/);
            if (!m) return;
            // "Category: Description"; lines without a category go under "Other".
            const c = m[2].match(/^([A-Za-z ]+):\s*(.+)$/);
            const def = (lines[i + 1] ?? "").match(/^hl\.bind\("([^"]+)"/);
            out.push({ keys: (def && rebinds[def[1]]) || m[1], cat: c ? c[1] : "Other", desc: c ? c[2] : m[2], line: i,
                // Composite entries ("SUPER (tap)", "1..0", "A / B") cover several binds: read-only.
                editable: /^hl\.bind\("[^"]+"/.test(lines[i + 1] ?? "") && !/[()]|\.\.| \/ |, /.test(m[1]) });
        });
        return out;
    }

    FileView {
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.defaultsText = text()
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/rei/keybinds.lua"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const r = {};
            const re = /^\s*\["([^"]+)"\] = "([^"]+)",/gm;
            for (let m = re.exec(text()); m; m = re.exec(text())) r[m[1]] = m[2];
            root.rebinds = r;
        }
    }
}
