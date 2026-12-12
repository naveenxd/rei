pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared UI state. Panels load lazily while their flag is true.
Singleton {
    id: root
    property bool controlCenterOpen: false
    property bool settingsOpen: false
    property string launcherMode: "" // "", "apps", "clipboard", "emoji"
    property int settingsTab: 0 // see SettingsModal.tabs
    property bool keybindsOpen: false
    // Screen recording (scripts/record.sh): start time in ~/.cache/rei/recording, empty when idle.
    readonly property bool recording: recordingSince > 0
    property real recordingSince: 0
    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/recording"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.recordingSince = Number(text().trim()) || 0
        onLoadFailed: root.recordingSince = 0
    }
    // A stale start time (wf-recorder killed hard, machine crashed) is cleared once at startup.
    Process {
        running: true
        command: ["sh", "-c", "pgrep -u \"$USER\" -x wf-recorder >/dev/null || : > \"$HOME/.cache/rei/recording\""]
    }
    // Alt+Tab: open while Alt is held; `switcherSteps` counts Tab presses (negative = back).
    property bool switcherOpen: false
    property Item barPopup: null // the bar hover popup shown last (bar/BarPopup.qml)
    property int switcherSteps: 0
    // Set on Alt release; the switcher commits once it has loaded its window list.
    property bool switcherCommitPending: false
    function closeSwitcher(): void {
        switcherOpen = false;
        switcherSteps = 0;
        switcherCommitPending = false;
    }
    // A click outside the Control Center closes it on press; if that click was the bar
    // button, its own toggle would reopen it. Ignore toggles right after a close.
    property real ccClosedAt: 0

    function toggleControlCenter() {
        if (!controlCenterOpen && Date.now() - ccClosedAt < 300) return;
        controlCenterOpen = !controlCenterOpen;
    }
    function closeControlCenter() {
        controlCenterOpen = false;
        ccClosedAt = Date.now();
    }
    function toggleLauncher(mode) {
        launcherMode = launcherMode === mode ? "" : mode;
    }
    function openSettings(tab) {
        controlCenterOpen = false;
        settingsTab = tab ?? 0;
        settingsOpen = true;
    }
}
