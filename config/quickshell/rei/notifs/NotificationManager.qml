pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs

// Notification daemon. Live popups = server.trackedNotifications.
// History holds plain copies so it survives dismissal.
Singleton {
    id: root

    property bool dndEnabled: false
    property var history: [] // newest first, max 25: { id, appName, appIcon, summary, body, time }
    readonly property var popups: server.trackedNotifications

    // Sound for a new notification (freedesktop sound theme via pw-play), at most one per 0.4 s
    // (a burst of notifications would otherwise pile up dings).
    // Skipped in DND, when turned off in Settings, or when the app asks for silence; an app's own
    // sound-file hint wins.
    property real lastSound: 0
    function playSound(n) {
        const h = n.hints ?? {};
        if (root.dndEnabled || !Prefs.notificationSounds || h["suppress-sound"]) return;
        const now = Date.now();
        if (now - lastSound < 400) return;
        lastSound = now;
        const file = typeof h["sound-file"] === "string" && h["sound-file"].startsWith("/") ? h["sound-file"]
            : "/usr/share/sounds/freedesktop/stereo/" + (n.urgency === NotificationUrgency.Critical ? "dialog-warning.oga" : "message.oga");
        Quickshell.execDetached(["pw-play", file]);
    }

    function clearHistory() { history = []; }
    function removeFromHistory(id) { history = history.filter(h => h.id !== id); }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        imageSupported: true

        onNotification: n => {
            // Transient ones (e.g. the reload toast) only pop up.
            if (!n.transient) root.history = [{
                id: n.id,
                appName: n.appName,
                appIcon: n.appIcon,
                summary: n.summary,
                body: n.body,
                time: new Date()
            }, ...root.history].slice(0, 25);
            // Untracked notifications are dropped by the server: that is the DND mute.
            if (!root.dndEnabled) n.tracked = true;
            root.playSound(n);
        }
    }
}
