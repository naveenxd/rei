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
    property real reiCheckedAt: 0
    readonly property int systemCount: ["system", "aur", "flatpak"].reduce((n, k) => n + Math.max(0, results[k]?.n ?? 0), 0)
    readonly property int reiCount: Math.max(0, results.rei?.n ?? 0)
    readonly property int total: systemCount + reiCount
    readonly property bool unsure: ["rei", "system", "aur", "flatpak"].some(k => results[k]?.n < 0)
    readonly property int problems: ["failed", "pacnew", "orphans"].filter(k => results[k]?.n > 0).length + (results.reboot ? 1 : 0)
    readonly property string headline: checking ? "Checking for updates…"
        : total > 0 ? total + " update" + (total > 1 ? "s" : "") + " available"
        : !checkedAt ? "Updates" : unsure ? "Could not check everything" : "Everything is up to date"

    readonly property bool isArch: (results.distro?.n ?? 1) === 1
    readonly property bool hasCheckupdates: (results.hascheckupdates?.n ?? 1) === 1
    readonly property string aurHelper: results.hasaur?.items[0] ?? ""
    readonly property bool hasFlatpak: (results.hasflatpak?.n ?? 0) === 1

    function check() {
        if (proc.running) return;
        results = {};
        selected = {};
        pkgUnchecked = {};
        proc.running = true;
    }
    // Only rei (git fetch + count), when the Updates page opens: cheap next to the package checks.
    readonly property bool checkingRei: reiProc.running
    readonly property string reiHead: results.reihead?.items[0] ?? ""
    function checkRei() {
        if (proc.running || reiProc.running || applyProc.running) return;
        reiProc.running = true;
    }
    function checkReiIfStale() {
        if (reiCheckedAt && Date.now() - reiCheckedAt < 5 * 60 * 1000) return;
        checkRei();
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
    property var selected: ({})     // source key -> bool (default true when n > 0)
    property var pkgUnchecked: ({}) // "source:pkgName" -> true when individually deselected
    function pkgName(line) { return (line.split(/\s+/)[0] ?? "").trim(); }
    function isSelected(k) { return selected[k] ?? true; }
    function isPkgSelected(k, pkg) { return isSelected(k) && !pkgUnchecked[k + ":" + pkg]; }
    function selectedPkgCount(k) {
        const items = results[k]?.items ?? [];
        if (!isSelected(k)) return 0;
        let c = 0;
        for (const l of items) if (!pkgUnchecked[k + ":" + pkgName(l)]) c++;
        return c;
    }
    function toggle(k) {
        const next = Object.assign({}, selected);
        const nextVal = !isSelected(k);
        next[k] = nextVal;
        selected = next;
        const nextPkg = Object.assign({}, pkgUnchecked);
        for (const key of Object.keys(nextPkg)) {
            if (key.startsWith(k + ":")) delete nextPkg[key];
        }
        pkgUnchecked = nextPkg;
    }
    function togglePkg(k, pkg) {
        const items = results[k]?.items ?? [];
        const nextPkg = Object.assign({}, pkgUnchecked);
        const nextSel = Object.assign({}, selected);
        if (!isSelected(k)) {
            nextSel[k] = true;
            for (const l of items) {
                const name = pkgName(l);
                if (name !== pkg) nextPkg[k + ":" + name] = true;
                else delete nextPkg[k + ":" + name];
            }
        } else {
            const key = k + ":" + pkg;
            if (nextPkg[key]) delete nextPkg[key];
            else nextPkg[key] = true;
            let remaining = 0;
            for (const l of items) if (!nextPkg[k + ":" + pkgName(l)]) remaining++;
            if (remaining === 0) {
                nextSel[k] = false;
                for (const l of items) delete nextPkg[k + ":" + pkgName(l)];
            }
        }
        pkgUnchecked = nextPkg;
        selected = nextSel;
    }
    function ignoredList(k) {
        if (!isSelected(k)) return "";
        const out = [];
        for (const l of (results[k]?.items ?? [])) {
            const name = pkgName(l);
            if (pkgUnchecked[k + ":" + name]) out.push(name);
        }
        return out.join(",");
    }
    function selectedFlatpakList() {
        if (!isSelected("flatpak")) return [];
        const out = [];
        for (const l of (results.flatpak?.items ?? [])) {
            const name = pkgName(l);
            if (!pkgUnchecked["flatpak:" + name]) out.push(name);
        }
        return out;
    }
    readonly property var chosen: ["rei", "system", "aur", "flatpak"].filter(k => (results[k]?.n ?? 0) > 0 && isSelected(k))
    function selectAll(on) {
        const next = Object.assign({}, selected);
        for (const k of ["rei", "system", "aur", "flatpak"]) next[k] = on;
        selected = next;
        pkgUnchecked = {};
    }
    property var log: []          // output lines, the last 400
    property var stepStatus: ({}) // key -> "running" | "ok" | "failed"
    property string step: ""      // key being updated
    property int applyExit: -1    // exit status of the last run; -1 = none yet
    property bool applying: false
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/rei"

    function apply(sources) {
        const targets = sources && sources.length ? sources : chosen;
        if (applying || proc.running || !targets.length) return;
        log = [];
        stepStatus = {};
        step = "";
        applyExit = -1;
        applying = true;
        Quickshell.execDetached([
            "env",
            "REI_IGNORE_SYSTEM=" + ignoredList("system"),
            "REI_IGNORE_AUR=" + ignoredList("aur"),
            "REI_FLATPAK_APPS=" + selectedFlatpakList().join(" "),
            script, "apply-bg"
        ].concat(targets));
    }

    function parseLog(content) {
        const lines = content.split("\n");
        const nextStatus = {};
        let curStep = "";
        const out = [];
        for (const line of lines) {
            const m = line.match(/^@@(step|done) (\w+)(?: (\d+))?$/);
            if (m) {
                nextStatus[m[2]] = m[1] === "step" ? "running" : m[3] === "0" ? "ok" : "failed";
                curStep = m[1] === "step" ? m[2] : "";
            } else if (line.trim()) {
                out.push(line);
            }
        }
        root.stepStatus = nextStatus;
        root.step = curStep;
        root.log = out.slice(-400);
    }

    FileView {
        path: root.cacheDir + "/update.log"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.parseLog(text())
    }

    FileView {
        path: root.cacheDir + "/update.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const s = text().trim();
            if (s.startsWith("running:")) {
                root.applying = true;
                root.applyExit = -1;
            } else if (s.startsWith("done:")) {
                const wasApplying = root.applying;
                root.applying = false;
                root.step = "";
                root.applyExit = Number(s.slice(5)) || 0;
                if (wasApplying) root.check();
            }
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
        onExited: {
            root.checkedAt = new Date();
            root.reiCheckedAt = Date.now();
            const now = Date.now();
            const stale = !Prefs.updatesNotifiedAt || now - Prefs.updatesNotifiedAt > 12 * 3600 * 1000;
            if (root.total > 0 && (root.total !== Prefs.updatesNotifiedTotal || stale)) {
                Prefs.updatesNotifiedTotal = root.total;
                Prefs.updatesNotifiedAt = now;
                const parts = [["system", "Pacman"], ["aur", "AUR"], ["flatpak", "Flatpak"], ["rei", "rei"]]
                    .filter(([k]) => (root.results[k]?.n ?? 0) > 0)
                    .map(([k, label]) => root.results[k].n + " " + label);
                if (parts.length > 0) {
                    Quickshell.execDetached([
                        "notify-send", "-a", "rei", "-i", "software-update-available",
                        "-h", "boolean:suppress-sound:true",
                        "Updates available (" + root.total + ")",
                        parts.join("  ·  ")
                    ]);
                }
            }
        }
    }
    Process {
        id: reiProc
        command: [root.script, "rei"]
        stdout: SplitParser { onRead: line => root.addRow(line) }
        onExited: root.reiCheckedAt = Date.now()
    }
}
