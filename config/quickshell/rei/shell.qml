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
}
