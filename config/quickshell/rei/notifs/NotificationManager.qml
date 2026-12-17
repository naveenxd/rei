pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs

// Notification daemon: popups, history (with the live notification while it is open), DND.
Singleton {
    id: root

    // Do Not Disturb lives in Prefs, so it survives restarts. Notifications still arrive and go to
    // the history; only the popup and the sound are skipped.
    readonly property bool dndEnabled: Prefs.dnd
    // History, newest first, max 25: { id, appName, appIcon, image, summary, body, time, urgency, n }.
    // `n` is the live Notification while the app keeps it open (its actions work until then);
    // the rest is a plain copy that stays after it closes.
    property var history: []
    property var popups: [] // Notifications shown as popups now (a popup hiding does not close it)
    property bool replying: false // true while an inline reply field is open on a popup
    onPopupsChanged: if (popups.length === 0) replying = false

    // Icon for a notification or a history entry: its image, else the app icon (path or theme name).
    function iconFor(appIcon, image) {
        if (image) return image;
        if (appIcon.startsWith("/")) return "file://" + appIcon;
        if (appIcon.startsWith("file:")) return appIcon;
        return appIcon ? Quickshell.iconPath(appIcon, true) : "";
    }

    // Sound for a new notification (bundled chime via pw-play), at most one per 0.4 s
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
        const sound = ["chime", "pop", "bell", "subtle"].includes(Prefs.notificationSound) ? Prefs.notificationSound : "chime";
        const file = typeof h["sound-file"] === "string" && h["sound-file"].startsWith("/") ? h["sound-file"]
            : Quickshell.shellDir + "/assets/sounds/" + (n.urgency === NotificationUrgency.Critical ? "notify-critical.oga" : sound + ".oga");
        Quickshell.execDetached(["pw-play", file]);
    }

    function hidePopup(n) {
        popups = popups.filter(p => p !== n);
        if (n?.transient) n.expire(); // not in the history: nothing else holds it
    }
    function clearHistory() {
        for (const h of history) h.n?.dismiss();
        history = [];
    }
    function removeFromHistory(id) {
        history.find(h => h.id === id)?.n?.dismiss();
        history = history.filter(h => h.id !== id);
    }
    function removeApp(appName) {
        for (const h of history) if (h.appName === appName) h.n?.dismiss();
        history = history.filter(h => h.appName !== appName);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true; // kept open so history actions keep working
            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p !== n);
                root.history = root.history.filter(h => h.n !== n && h.id !== n.id);
            });
            // Transient ones (e.g. the reload toast) only pop up.
            if (!n.transient) {
                const next = [{
                    id: n.id, appName: n.appName || "Unknown app", appIcon: n.appIcon, image: n.image,
                    summary: n.summary, body: n.body, time: new Date(), urgency: n.urgency, n: n
                }, ...root.history];
                for (const old of next.slice(25)) old.n?.dismiss();
                root.history = next.slice(0, 25);
            }
            if (!root.dndEnabled) {
                const nextPopups = [n, ...root.popups];
                while (nextPopups.length > 3) {
                    let dropIdx = -1;
                    for (let i = nextPopups.length - 1; i >= 0; i--) {
                        if (nextPopups[i].urgency !== NotificationUrgency.Critical) {
                            dropIdx = i;
                            break;
                        }
                    }
                    if (dropIdx < 0) break;
                    const [dropped] = nextPopups.splice(dropIdx, 1);
                    if (dropped?.transient) dropped.expire();
                }
                root.popups = nextPopups;
            }
            else if (n.transient) n.expire();
            root.playSound(n);
        }
    }
}
