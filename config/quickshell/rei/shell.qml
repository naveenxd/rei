//@ pragma Env QT_QUICK_BACKEND=software
// Software rendering: ~90 MB RSS vs ~175 MB with the GL stack loaded (see CLAUDE.md budget).
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.osd
import qs.notifs
import qs.control
import qs.launcher
import qs.overlays

ShellRoot {
    Variants {
        model: Quickshell.screens
        TopBar {}
    }

    OsdPopup {}
    NotificationPopups {}

    // Panels exist only while open: no window, no textures when closed.
    LazyLoader {
        active: ShellState.controlCenterOpen
        ControlCenter {}
    }
    LazyLoader {
        active: ShellState.settingsOpen
        SettingsModal {}
    }
    LazyLoader {
        active: ShellState.launcherMode !== ""
        LauncherModal {}
    }
    LazyLoader {
        active: ShellState.keybindsOpen
        KeybindsOverlay {}
    }
    LazyLoader {
        active: ShellState.switcherOpen
        Switcher {}
    }

    // qs -c rei ipc call launcher apps | clipboard | emoji   (calling the open mode again closes it)
    IpcHandler {
        target: "launcher"
        function apps(): void { ShellState.toggleLauncher("apps"); }
        function clipboard(): void { ShellState.toggleLauncher("clipboard"); }
        function emoji(): void { ShellState.toggleLauncher("emoji"); }
    }

    // qs -c rei ipc call control toggle
    IpcHandler {
        target: "control"
        function toggle(): void { ShellState.toggleControlCenter(); }
    }
    // qs -c rei ipc call settings toggle | wallpapers | keybinds
    IpcHandler {
        target: "settings"
        function toggle(): void {
            if (ShellState.settingsOpen) ShellState.settingsOpen = false;
            else ShellState.openSettings(0);
        }
        function wallpapers(): void { ShellState.openSettings(0); }
        function keybinds(): void { ShellState.openSettings(4); }
    }

    // qs -c rei ipc call keybinds toggle   (Super + /)
    IpcHandler {
        target: "keybinds"
        function toggle(): void { ShellState.keybindsOpen = !ShellState.keybindsOpen; }
    }

    // qs -c rei ipc call switcher next | prev | commit | cancel   (driven by the Alt+Tab submap)
    IpcHandler {
        target: "switcher"
        function next(): void { ShellState.switcherSteps++; ShellState.switcherOpen = true; }
        function prev(): void { ShellState.switcherSteps--; ShellState.switcherOpen = true; }
        function commit(): void { if (ShellState.switcherOpen) ShellState.switcherCommitRequested(); }
        function cancel(): void { ShellState.switcherCancelRequested(); }
    }

    // scripts/record.sh reports recording state: qs -c rei ipc call recorder started | stopped
    IpcHandler {
        target: "recorder"
        function started(): void { ShellState.recording = true; }
        function stopped(): void { ShellState.recording = false; }
    }
}
