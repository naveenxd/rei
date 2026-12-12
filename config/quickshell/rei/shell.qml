//@ pragma Env QT_QUICK_BACKEND=software
// Icon theme: QS_ICON_THEME from scripts/shell.sh (follows light/dark; see look.sh).
// Software rendering: ~90 MB RSS vs ~175 MB with the GL stack loaded (see CLAUDE.md budget).
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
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

    // Alt+Tab submap in keybinds.lua sends these as Hyprland global shortcuts (ordered, no process spawn).
    GlobalShortcut { name: "switcherNext"; onPressed: { ShellState.switcherSteps++; ShellState.switcherOpen = true; } }
    GlobalShortcut { name: "switcherPrev"; onPressed: { ShellState.switcherSteps--; ShellState.switcherOpen = true; } }
    // Commit comes from the Alt *release* bind, and Hyprland forwards a key release as a
    // shortcut release: act on either edge (both are idempotent).
    GlobalShortcut {
        name: "switcherCommit"
        onPressed: if (ShellState.switcherOpen) ShellState.switcherCommitPending = true
        onReleased: if (ShellState.switcherOpen) ShellState.switcherCommitPending = true
    }
    GlobalShortcut { name: "switcherCancel"; onPressed: ShellState.closeSwitcher(); onReleased: ShellState.closeSwitcher() }

    // qs -c rei ipc call switcher next | prev | commit | cancel   (same actions, for scripts)
    IpcHandler {
        target: "switcher"
        function next(): void { ShellState.switcherSteps++; ShellState.switcherOpen = true; }
        function prev(): void { ShellState.switcherSteps--; ShellState.switcherOpen = true; }
        function commit(): void { if (ShellState.switcherOpen) ShellState.switcherCommitPending = true; }
        function cancel(): void { ShellState.closeSwitcher(); }
    }

}
