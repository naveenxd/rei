pragma Singleton
import QtQuick
import Quickshell

// Shared by all monitors. Keep the deadline independent of popup lifetime and missed ticks.
Singleton {
    id: focusClock
    property double deadline: 0
    property int remaining: 0
    property int total: 0
    readonly property bool active: remaining > 0
    readonly property bool paused: active && deadline === 0
    readonly property string label: (paused ? "Ⅱ  " : "") + Math.floor(remaining / 60)
        + ":" + String(remaining % 60).padStart(2, "0")

    function start(minutes: int) {
        total = minutes * 60;
        remaining = total;
        deadline = Date.now() + total * 1000;
    }
    function stop() {
        deadline = 0;
        remaining = 0;
    }
    function togglePause() {
        if (active) deadline = paused ? Date.now() + remaining * 1000 : 0;
    }
    Timer {
        interval: 1000
        repeat: true
        running: focusClock.deadline > 0
        onTriggered: {
            focusClock.remaining = Math.max(0, Math.ceil((focusClock.deadline - Date.now()) / 1000));
            if (!focusClock.active) {
                focusClock.stop();
                Quickshell.execDetached(["notify-send", "-a", "rei", "Focus complete", "Time for a break"]);
            }
        }
    }
}
