pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon. Live popups = server.trackedNotifications.
// History holds plain copies so it survives dismissal.
Singleton {
    id: root

    property bool dndEnabled: false
    property var history: [] // newest first, max 25: { id, appName, appIcon, summary, body, time }
    readonly property var popups: server.trackedNotifications

    function clearHistory() { history = []; }
    function removeFromHistory(id) { history = history.filter(h => h.id !== id); }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        imageSupported: true

        onNotification: n => {
            root.history = [{
                id: n.id,
                appName: n.appName,
                appIcon: n.appIcon,
                summary: n.summary,
                body: n.body,
                time: new Date()
            }, ...root.history].slice(0, 25);
            // Untracked notifications are dropped by the server: that is the DND mute.
            if (!root.dndEnabled) n.tracked = true;
        }
    }
}
