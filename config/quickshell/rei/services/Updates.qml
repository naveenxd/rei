pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Update and health results from scripts/updates.sh. It uses the network, so it runs when Home
// opens with nothing from the last 6 hours, or on request; never on a timer.
Singleton {
    id: root
    readonly property string script: Quickshell.shellDir + "/scripts/updates.sh"
    property var results: ({}) // key -> { n: count (-1 = could not check), items: [] }
    readonly property bool checking: proc.running
    property var checkedAt: null // Date of the last finished check
    readonly property int systemCount: ["system", "aur", "flatpak"].reduce((n, k) => n + Math.max(0, results[k]?.n ?? 0), 0)
    readonly property int reiCount: Math.max(0, results.rei?.n ?? 0)
    readonly property int total: systemCount + reiCount
    readonly property bool unsure: ["rei", "system", "aur", "flatpak"].some(k => results[k]?.n < 0)
    readonly property int problems: ["failed", "pacnew", "orphans"].filter(k => results[k]?.n > 0).length + (results.reboot ? 1 : 0)
    readonly property string headline: checking ? "Checking for updates…"
        : total > 0 ? total + " update" + (total > 1 ? "s" : "") + " available"
        : !checkedAt ? "Updates" : unsure ? "Could not check everything" : "Everything is up to date"

    function check() {
        if (proc.running) return;
        results = {};
        selected = {};
        proc.running = true;
    }
    // Only rei (git fetch + count), when the Updates page opens: cheap next to the package checks.
    readonly property bool checkingRei: reiProc.running
    readonly property string reiHead: results.reihead?.items[0] ?? ""
    function checkRei() {
        if (proc.running || reiProc.running || applyProc.running) return;
        reiProc.running = true;
    }
    function updateRei() {
        if (applyProc.running || proc.running || reiProc.running) return;
        log = [];
        stepStatus = {};
        applyExit = -1;
        applyProc.command = [script, "apply", "rei"];
        applyProc.running = true;
    }
    function checkIfStale() {
        if (!Prefs.autoUpdates) return;
        if (!checkedAt || Date.now() - checkedAt.getTime() > 6 * 3600 * 1000) check();
    }
    // what: see updates.sh run. Opens a terminal, so Settings has to get out of the way.
    function run(what) {
        ShellState.settingsOpen = false;
        Quickshell.execDetached([script, "run", what]);
        checkedAt = null; // the answer is about to change: check again next time
        results = {};
    }

    // --- Updating from the page: chosen sources, live output, per-source result ---
    property var selected: ({}) // key -> bool, only where the user changed the default (every source with updates)
    function isSelected(k) { return selected[k] ?? true; }
    function toggle(k) {
        const next = Object.assign({}, selected);
        next[k] = !isSelected(k);
        selected = next;
    }
    readonly property var chosen: ["system", "aur", "flatpak"].filter(k => (results[k]?.n ?? 0) > 0 && isSelected(k))
    property var log: []          // output lines, the last 400
    property var stepStatus: ({}) // key -> "running" | "ok" | "failed"
    property string step: ""      // key being updated
    property int applyExit: -1    // exit status of the last run; -1 = none yet
    readonly property bool applying: applyProc.running
    function apply() {
        if (applyProc.running || proc.running || !chosen.length) return;
        log = [];
        stepStatus = {};
        applyExit = -1;
        applyProc.command = [script, "apply"].concat(chosen);
        applyProc.running = true;
    }

    Process {
        id: applyProc
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/^@@(step|done) (\w+)(?: (\d+))?$/);
                if (m) {
                    const next = Object.assign({}, root.stepStatus);
                    next[m[2]] = m[1] === "step" ? "running" : m[3] === "0" ? "ok" : "failed";
                    root.stepStatus = next;
                    root.step = m[1] === "step" ? m[2] : "";
                } else if (line.trim()) root.log = root.log.concat([line]).slice(-400);
            }
        }
        onExited: code => {
            root.applyExit = code;
            root.step = "";
            root.check(); // counts and health change after an update
        }
    }

    function addRow(line) {
        const [key, n, items] = line.split("\t");
        const next = Object.assign({}, results);
        next[key] = { n: Number(n), items: items ? items.split("\x1f") : [] };
        results = next;
    }
    Process {
        id: proc
        command: [root.script, "check"]
        stdout: SplitParser { onRead: line => root.addRow(line) }
        onExited: root.checkedAt = new Date()
    }
    Process {
        id: reiProc
        command: [root.script, "rei"]
        stdout: SplitParser { onRead: line => root.addRow(line) }
    }
}
