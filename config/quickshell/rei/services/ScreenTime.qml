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
    property string today: key(new Date()) // refreshed on account() and flush timer
    readonly property var todayData: days[today] ?? { total: 0, apps: {} }
    property real last: Date.now()
    property bool dirty: false

    readonly property string app: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property bool active: !idle.isIdle || Caffeine.active || Prefs.screenTimeAlways

    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }

    function credit(k, forApp, dt) {
        if (dt <= 0) return;
        const d = days[k] ?? { total: 0, apps: {} };
        const apps = Object.assign({}, d.apps);
        apps[forApp] = (apps[forApp] ?? 0) + dt;
        const next = Object.assign({}, days);
        next[k] = { total: d.total + dt, apps: apps };
        days = next;
        dirty = true;
    }

    // Credit the time since the last call to the app that was focused during it (or "_desktop"
    // when no window is focused). Ignores large gaps (> 3 min, e.g. suspend/sleep) and splits
    // cleanly across midnight.
    function account(forApp) {
        const now = Date.now(), prev = last;
        last = now;
        const rawDt = (now - prev) / 1000;
        if (!Prefs.screenTime || !loaded || rawDt <= 0 || rawDt > 180 || !root.wasActive) return;
        const target = forApp || "_desktop";
        const dt = Math.min(rawDt, 120);
        const startDate = new Date(now - dt * 1000);
        const endDate = new Date(now);
        const kStart = key(startDate), kEnd = key(endDate);
        if (kEnd !== today) today = kEnd;
        if (kStart === kEnd) {
            credit(kEnd, target, dt);
        } else {
            const midnight = new Date(endDate.getFullYear(), endDate.getMonth(), endDate.getDate()).getTime();
            const before = Math.max(0, (midnight - startDate.getTime()) / 1000);
            const after = Math.max(0, dt - before);
            credit(kStart, target, before);
            credit(kEnd, target, after);
        }
    }
    property string wasApp: ""
    property bool wasActive: true
    onAppChanged: { account(wasApp); wasApp = app; }
    onActiveChanged: { account(wasApp); wasActive = active; }

    function clearDay(k) {
        const next = Object.assign({}, days);
        delete next[k];
        days = next;
        dirty = true;
        save();
    }

    function save() {
        if (!dirty) return;
        dirty = false;
        const keep = Object.keys(days).sort().slice(-30), out = {};
        for (const k of keep) out[k] = days[k];
        file.setText(JSON.stringify(out));
    }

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
