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

    function check() {
        if (proc.running) return;
        results = {};
        proc.running = true;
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

    Process {
        id: proc
        command: [root.script, "check"]
        stdout: SplitParser {
            onRead: line => {
                const [key, n, items] = line.split("\t");
                const next = Object.assign({}, root.results);
                next[key] = { n: Number(n), items: items ? items.split("\x1f") : [] };
                root.results = next;
            }
        }
        onExited: root.checkedAt = new Date()
    }
}
