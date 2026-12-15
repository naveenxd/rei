pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// CPU, memory, swap and CPU temperature from /proc and sysfs, sampled every 3 s (these kernel
// counters have no change events). Fractions are 0..1; sizes are KiB.
Singleton {
    id: root
    property real cpu: 0
    property real mem: 0
    property real memUsed: 0
    property real memTotal: 0
    property real swap: 0
    property real swapUsed: 0
    property real swapTotal: 0
    property real temp: NaN // °C
    property real disk: 0
    property string diskDetail: ""
    property real diskUpdatedAt: 0
    // Last 40 samples (2 minutes), oldest first, for the graphs.
    property var cpuHistory: []
    property var memHistory: []
    readonly property int historySize: 40
    property var last: null
    property string tempPath: ""

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0);
            if (total > 0 && isFinite(idle)) {
                if (root.last && total > root.last.total)
                    root.cpu = 1 - (idle - root.last.idle) / (total - root.last.total);
                root.last = { idle, total };
            }
            // History only feeds the optional graphs (Settings › Features).
            if (Prefs.resourceGraphs) {
                root.cpuHistory = [...root.cpuHistory, root.cpu].slice(-root.historySize);
                root.memHistory = [...root.memHistory, root.mem].slice(-root.historySize);
            } else if (root.cpuHistory.length) {
                root.cpuHistory = [];
                root.memHistory = [];
            }
        }
    }
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number((meminfo.text().match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) ?? [0, 0])[1]);
            root.memTotal = kb("MemTotal");
            root.memUsed = root.memTotal - kb("MemAvailable");
            root.mem = root.memTotal ? root.memUsed / root.memTotal : 0;
            root.swapTotal = kb("SwapTotal");
            root.swapUsed = root.swapTotal - kb("SwapFree");
            root.swap = root.swapTotal ? root.swapUsed / root.swapTotal : 0;
        }
    }
    FileView {
        id: tempFile
        path: root.tempPath
        printErrors: false
        onLoaded: root.temp = Number(text()) / 1000
    }

    // CPU temperature: Intel package zone (x86_pkg_temp), AMD hwmon (k10temp, zenpower; Tctl is
    // temp1), else the first thermal zone.
    Process {
        running: Prefs.barResources && root.tempPath === ""
        command: ["sh", "-c", "for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type)\" = x86_pkg_temp ] && { echo $z/temp; exit; }; done; for h in /sys/class/hwmon/hwmon*; do case \"$(cat $h/name 2>/dev/null)\" in k10temp|zenpower) [ -r $h/temp1_input ] && { echo $h/temp1_input; exit; } ;; esac; done; ls -d /sys/class/thermal/thermal_zone0/temp 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.tempPath = text.trim() }
    }

    // Root disk usage: shared across all monitors and throttled for popup opens.
    Process {
        id: diskProc
        command: ["df", "-k", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [used, size] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                root.disk = size ? used / size : 0;
                root.diskDetail = (used / 1048576).toFixed(1) + " / " + (size / 1048576).toFixed(1) + " GB";
                root.diskUpdatedAt = Date.now();
            }
        }
    }
    Timer {
        interval: 60000
        running: Prefs.barResources && Prefs.barDisk
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshDisk(true)
    }
    function refreshDisk(force) {
        if (!force && Date.now() - diskUpdatedAt < 10000) return;
        if (!diskProc.running) diskProc.running = true;
    }

    // Only the bar's resources pill (and its popup) shows these: no sampling while it is off.
    Timer {
        interval: 3000
        running: Prefs.barResources
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
    // CPU use needs two samples: take the second one soon after start.
    Timer { interval: 500; running: Prefs.barResources; onTriggered: root.sample() }

    // Each sample reloads the files; the numbers update when the new text arrives.
    function sample() {
        stat.reload();
        meminfo.reload();
        if (root.tempPath) tempFile.reload();
    }
}
