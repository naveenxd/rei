pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight state from sysfs (inotify, no polling); writes go through brightnessctl.
Singleton {
    id: root
    property string device: ""
    property real max: 1
    property int raw: 0
    readonly property real value: Math.min(1, raw / max) // 0..1; max may load after raw
    property bool ready: false  // false until the startup value is read
    signal updated()            // every change after startup, even to the same value

    function set(frac: real) {
        pending = Math.max(0.01, Math.min(1, frac)); // never 0: that blanks the panel
        if (!flush.running) flush.start();
    }

    property real pending: -1
    // Throttle: at most one brightnessctl per 40 ms while a slider is dragged.
    Timer {
        id: flush
        interval: 40
        onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(root.pending * 100) + "%"])
    }

    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight | head -n1"]
        stdout: StdioCollector { onStreamFinished: root.device = text.trim() }
    }

    FileView {
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
        onLoaded: root.max = Math.max(1, parseInt(text()))
    }

    FileView {
        path: root.device ? `/sys/class/backlight/${root.device}/brightness` : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.raw = parseInt(text());
            if (root.ready) root.updated();
            root.ready = true;
        }
    }
}
