pragma Singleton
import Quickshell

// App icon lookup: desktop entry icon for an app id, as an Image source URL.
Singleton {
    function forApp(appId: string): string {
        // DesktopEntries loads asynchronously; touching the list makes bindings re-run once ready.
        if (!appId || DesktopEntries.applications.values.length === 0) return "";
        const icon = DesktopEntries.heuristicLookup(appId)?.icon ?? appId;
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, "application-x-executable");
    }
}
