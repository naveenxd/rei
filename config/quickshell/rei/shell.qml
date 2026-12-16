//@ pragma Env QT_QUICK_BACKEND=software
//@ pragma Env QS_NO_RELOAD_POPUP=1
// Icon theme: QS_ICON_THEME from scripts/shell.sh (follows light/dark; see look.sh).
// Software rendering: ~90 MB RSS vs ~175 MB with the GL stack loaded (see CLAUDE.md budget).
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import qs
import qs.bar
import qs.osd
import qs.notifs
import qs.control
import qs.launcher
import qs.overlays
import qs.services

ShellRoot {
    // Screen time tracking runs for the whole session (services/ScreenTime.qml).
    readonly property bool screenTimeReady: ScreenTime.loaded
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
        active: ShellState.pickerOpen
        WallpaperPicker {}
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
    LazyLoader {
        active: ShellState.sessionOpen
        SessionModal {}
    }
    LazyLoader {
        active: ShellState.screenshotPath !== ""
        ScreenshotToast { path: ShellState.screenshotPath }
    }

    // The session's polkit agent (password prompts for pkexec, systemctl, ...). The dialog exists
    // only while a request is open.
    PolkitAgent { id: polkit }
    LazyLoader {
        active: polkit.isActive && polkit.flow !== null
        PolkitModal { flow: polkit.flow }
    }

    // qs -c rei ipc call launcher apps | clipboard | emoji   (calling the open mode again closes it)
    IpcHandler {
        target: "launcher"
        function apps(): void { ShellState.toggleLauncher("apps"); }
        function clipboard(): void { ShellState.toggleLauncher("clipboard"); }
        function emoji(): void { ShellState.toggleLauncher("emoji"); }
    }

    // qs -c rei ipc call focus start 25 | pause | stop | status
    IpcHandler {
        target: "focus"
        function start(minutes: int): string {
            if (minutes < 1 || minutes > 180) return "Choose 1 to 180 minutes";
            FocusTimer.start(minutes);
            return FocusTimer.label;
        }
        function pause(): void { FocusTimer.togglePause(); }
        function stop(): void { FocusTimer.stop(); }
        function status(): string { return FocusTimer.active ? FocusTimer.label : "Idle"; }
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
        function wallpapers(): void { ShellState.openPicker(); }
        function keybinds(): void { ShellState.openSettings(5); }
        function updates(): void { ShellState.openSettings(9); }
        function about(): void { ShellState.openSettings(8); }
    }

    // qs -c rei ipc call keybinds toggle   (Super + /)
    IpcHandler {
        target: "keybinds"
        function toggle(): void { ShellState.keybindsOpen = !ShellState.keybindsOpen; }
    }

    // qs -c rei ipc call session toggle | open | close   (Ctrl + Alt + Delete)
    IpcHandler {
        target: "session"
        function toggle(): void { ShellState.sessionOpen = !ShellState.sessionOpen; }
        function open(): void { ShellState.closeControlCenter(); ShellState.sessionOpen = true; }
        function close(): void { ShellState.sessionOpen = false; }
    }

    // Alt+Tab submap in keybinds.lua sends these as Hyprland global shortcuts (ordered, no process spawn).
    GlobalShortcut { name: "switcherNext"; onPressed: ShellState.switcherStep(1) }
    GlobalShortcut { name: "switcherPrev"; onPressed: ShellState.switcherStep(-1) }
    GlobalShortcut {
        name: "altHeld"
        onPressed: ShellState.altDown = true
        onReleased: {
            ShellState.altDown = false;
            if (ShellState.switcherOpen) ShellState.switcherCommitPending = true;
        }
    }

    // qs -c rei ipc call switcher next | prev | commit | cancel   (same actions, for scripts)
    IpcHandler {
        target: "screenshot"
        // Called by scripts/screenshot.sh. A new screenshot replaces the toast (and restarts its timer).
        function show(path: string): void {
            ShellState.screenshotPath = "";
            ShellState.screenshotPath = path;
        }
        function dismiss(): void { ShellState.screenshotPath = ""; }
    }
    IpcHandler {
        target: "switcher"
        function next(): void { ShellState.switcherStep(1); }
        function prev(): void { ShellState.switcherStep(-1); }
        function commit(): void { if (ShellState.switcherOpen) ShellState.switcherCommitPending = true; }
        function cancel(): void { ShellState.closeSwitcher(); }
    }

}
