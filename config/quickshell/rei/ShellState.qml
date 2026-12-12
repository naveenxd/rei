pragma Singleton
import Quickshell

// Shared UI state. Panels load lazily while their flag is true.
Singleton {
    property bool controlCenterOpen: false
    property bool settingsOpen: false
    property string launcherMode: "" // "", "apps", "clipboard", "emoji"
    property int settingsTab: 0 // 0 wallpapers, 1 appearance, 2 keybindings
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
