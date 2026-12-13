pragma Singleton
import QtQuick
import Quickshell

// Live Hyprland option changes (hyprctl eval, throttled) and per-user persistence in ~/.config/rei/
// through scripts/user-set.sh. Defaults are read from the rei config files.
Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.config/hypr/"
    property var pending: ({}) // "section.sub.key" -> value

    // apply("decoration.blur", "passes", 2) -> hl.config({ decoration = { blur = { passes = 2 } } })
    function apply(path: string, key: string, value) {
        const p = Object.assign({}, pending);
        p[path + "." + key] = value;
        pending = p;
        if (!flush.running) flush.start();
    }

    // Saves a change for this user in ~/.config/rei/ (scripts/user-set.sh); the repo files stay the
    // defaults. Options with a Hyprland path go to settings.lua, others to `file` (hypridle.conf).
    // `then`: optional shell command run after saving (e.g. restart a daemon).
    function saveUser(path: string, file: string, key: string, value, then: string) {
        const target = path ? "settings.lua" : file;
        const k = path ? path + "." + key : key;
        Quickshell.execDetached(["sh", "-c", '"$1" "$2" "$3" "$4" && { [ -z "$5" ] || sh -c "$5"; }', "sh",
            Quickshell.shellDir + "/scripts/user-set.sh", target, k, String(value), then || ""]);
    }

    // First `key = value` in a config text: number, bool or quoted string.
    function read(text: string, key: string): var {
        // A quoted string may hold commas ("us,de"); other values end at the first comma.
        const m = text.match(new RegExp("^\\s*" + key.replace(/\$/g, "\\$") + ' = ("[^"\\n]*"|[^,\\n]+)', "m"));
        if (!m) return undefined;
        const v = m[1].trim();
        if (v === "true" || v === "false") return v === "true";
        if (v.startsWith('"')) return v.slice(1, v.lastIndexOf('"'));
        return parseFloat(v);
    }

    Timer {
        id: flush
        interval: 60
        onTriggered: {
            const tree = {};
            for (const [full, v] of Object.entries(root.pending)) {
                const parts = full.split(".");
                let node = tree;
                for (let i = 0; i < parts.length - 1; i++) node = node[parts[i]] = node[parts[i]] || {};
                node[parts[parts.length - 1]] = v;
            }
            root.pending = {};
            // Strings become quoted Lua strings (JSON escapes are valid Lua escapes).
            const lua = o => typeof o === "object"
                ? "{ " + Object.entries(o).map(([k, v]) => k + " = " + lua(v)).join(", ") + " }"
                : typeof o === "string" ? JSON.stringify(o) : String(o);
            Quickshell.execDetached(["hyprctl", "eval", "hl.config(" + lua(tree) + ")"]);
        }
    }
}
