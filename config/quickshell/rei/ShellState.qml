pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Shared UI state. Panels load lazily while their flag is true.
Singleton {
    id: root
    property bool controlCenterOpen: false
    property bool settingsOpen: false
    property string launcherMode: "" // "", "apps", "clipboard", "emoji"
    property int settingsTab: 0 // see SettingsModal.tabs
    property var sysinfo: ({}) // last scripts/sysinfo.sh result, so About opens filled in
    property real sysinfoAt: 0
    property bool pickerOpen: false // control/WallpaperPicker.qml
    property bool keybindsOpen: false
    property bool sessionOpen: false // overlays/SessionModal.qml
    property bool takingScreenshot: false // pauses HyprlandFocusGrab while slurp is open
    property string screenshotPath: "" // overlays/ScreenshotToast.qml, shown while set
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
    property Item barPopup: null // the bar hover popup shown last (bar/BarPopup.qml)
    // Alt+Tab: open while Alt is held; `switcherSteps` counts Tab presses (negative = back).
    property bool switcherOpen: false
    property int switcherSteps: 0
    // Set on Alt release; the switcher commits once it has loaded its window list.
    property bool switcherCommitPending: false
    property bool altDown: false // from the altHeld global shortcut (keybinds.lua)
    function switcherStep(d: int): void {
        switcherSteps += d;
        switcherOpen = true;
        // Alt not seen as held (shell restarted while holding it): act as a quick tap.
        if (!altDown) switcherCommitPending = true;
    }
    function closeSwitcher(): void {
        switcherOpen = false;
        switcherSteps = 0;
        switcherCommitPending = false;
    }
    // Focus a window once the switcher is gone: while its layer holds the keyboard, Hyprland would
    // hand focus back to the previous window as the layer closes.
    function switcherFocus(address: string): void {
        closeSwitcher();
        focusAfterSwitcher.address = address;
        focusAfterSwitcher.restart();
    }
    Timer {
        id: focusAfterSwitcher
        property string address
        interval: 50
        onTriggered: Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`)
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
    function openPicker() {
        controlCenterOpen = false;
        settingsOpen = false;
        pickerOpen = true;
    }
    function openSettings(tab) {
        controlCenterOpen = false;
        settingsTab = tab ?? 0;
        settingsOpen = true;
    }

    // Profile picture: the file dialog is a normal window, which the Settings overlay would cover
    // (and losing focus closes Settings). Hide Settings, pick, then reopen it on the same tab.
    property string avatarError: ""
    function pickAvatar(tab: int): void {
        if (avatarPicker.running) return;
        avatarError = "";
        avatarPicker.reopenTab = tab;
        settingsOpen = false;
        avatarPicker.running = true;
    }
    Process {
        id: avatarPicker
        property int reopenTab: 0
        command: [Quickshell.shellDir + "/scripts/avatar-set.sh"]
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "ok") Prefs.avatarVersion++ }
        stderr: StdioCollector { onStreamFinished: root.avatarError = text.trim() }
        onExited: root.openSettings(reopenTab)
    }
}
