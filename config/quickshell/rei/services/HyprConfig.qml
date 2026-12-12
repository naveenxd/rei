pragma Singleton
import QtQuick
import Quickshell

// Live Hyprland option changes (hyprctl eval, throttled) and persistence to the rei config
// files through scripts/hypr-set.sh (validated, in-place edit).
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

    function save(file: string, key: string, value) {
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/hypr-set.sh", dir + file, key, String(value)]);
    }

    // Save, then run a follow-up shell command (e.g. reload or restart a daemon).
    function saveThen(file: string, key: string, value, then: string) {
        Quickshell.execDetached(["sh", "-c", '"$1" "$2" "$3" "$4" && sh -c "$5"', "sh",
            Quickshell.shellDir + "/scripts/hypr-set.sh", dir + file, key, String(value), then]);
    }

    // First `key = value` in a config text: number, bool or quoted string.
    function read(text: string, key: string): var {
        const m = text.match(new RegExp("^\\s*" + key.replace(/\$/g, "\\$") + " = ([^,\\n]+)", "m"));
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
            const lua = o => typeof o === "object"
                ? "{ " + Object.entries(o).map(([k, v]) => k + " = " + lua(v)).join(", ") + " }"
                : String(o);
            Quickshell.execDetached(["hyprctl", "eval", "hl.config(" + lua(tree) + ")"]);
        }
    }
}
