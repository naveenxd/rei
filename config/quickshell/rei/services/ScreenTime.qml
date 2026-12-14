pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

// Screen time (digital wellbeing): seconds of active use per day and per app. Time counts while
// the session is not idle (2 min without input; idle inhibitors such as video players keep it
// counting) and goes to the focused app. Only focused-app time counts: desktop time with no
// window focused adds nothing, so total always equals the sum of the app times. Accounting
// happens on focus/idle changes and a 1-min flush, so there is no fast timer. Kept for 30 days
// in ~/.local/share/rei/screentime.json.
Singleton {
    id: root
    // { "YYYY-MM-DD": { total: s, apps: { appId: s } } }
    property var days: ({})
    property bool loaded: false
    property string today: key(new Date()) // refreshed by the flush timer
    readonly property var todayData: days[today] ?? { total: 0, apps: {} }
    property real last: Date.now()

    readonly property string app: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property bool active: !idle.isIdle

    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }

    // Credit the time since the last call to the app that was focused during it. With no focused
    // app nothing counts (total stays equal to the sum of app times), but `last` still resets.
    function account(forApp) {
        const now = Date.now(), dt = Math.min((now - last) / 1000, 120);
        last = now;
        if (!Prefs.screenTime || !loaded || dt <= 0 || !root.wasActive || !forApp) return;
        const k = key(new Date(now)), d = days[k] ?? { total: 0, apps: {} };
        d.total += dt;
        d.apps[forApp] = (d.apps[forApp] ?? 0) + dt;
        const next = Object.assign({}, days); // new object, so bindings update
        next[k] = d;
        days = next;
    }
    property string wasApp: ""
    property bool wasActive: true
    onAppChanged: { account(wasApp); wasApp = app; }
    onActiveChanged: { account(wasApp); wasActive = active; }

    function save() {
        const keep = Object.keys(days).sort().slice(-30), out = {};
        for (const k of keep) out[k] = days[k];
        file.setText(JSON.stringify(out));
    }

    Process { running: true; command: ["sh", "-c", "mkdir -p \"$HOME/.local/share/rei\" && chmod 700 \"$HOME/.local/share/rei\""] }

    IdleMonitor {
        id: idle
        enabled: Prefs.screenTime
        timeout: 120
        respectInhibitors: true
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/share/rei/screentime.json"
        printErrors: false
        onLoaded: { try { root.days = JSON.parse(text()); } catch (e) { root.days = {}; } root.loaded = true; root.last = Date.now(); }
        onLoadFailed: { root.loaded = true; root.last = Date.now(); }
    }

    Timer {
        interval: 60000
        running: Prefs.screenTime
        repeat: true
        onTriggered: { root.account(root.wasApp); root.today = root.key(new Date()); root.save(); }
    }

    Component.onCompleted: wasApp = app
    Component.onDestruction: { account(wasApp); save(); }
}
