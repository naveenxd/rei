import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs
import qs.bar
import qs.control
import qs.services

// Home: the look, sound and power, today's screen time and updates. The sidebar does the navigating.
Page {
    id: page
    spacing: 12
    readonly property int hour: new Date().getHours()
    title: (hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening")
        + ", " + (Prefs.displayName || Quickshell.env("USER"))

    readonly property string home: Quickshell.env("HOME")
    property string wallpaper: ""
    property string mode: "dark"
    property string scheme: "scheme-content"
    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [page.sink] }

    readonly property var topApps: Object.entries(ScreenTime.todayData.apps)
        .map(([id, s]) => ({ id, s })).sort((a, b) => b.s - a.s).slice(0, 2)

    function duration(s) {
        const m = Math.round(s / 60);
        return (m >= 60 ? Math.floor(m / 60) + "h " : "") + m % 60 + "m";
    }
    function appName(id) {
        if (id === "_desktop") return "Desktop";
        void DesktopEntries.applications.values; // re-run once entries load
        return DesktopEntries.heuristicLookup(id)?.name ?? id;
    }
    function retheme(flag, value) {
        Quickshell.execDetached([home + "/.config/matugen/wallpaper.sh", flag, value]);
    }

    BarText {
        Layout.topMargin: -10
        text: Qt.formatDate(new Date(), "dddd, d MMMM")
        font.pixelSize: 12
        color: Theme.fgVariant
    }

    // Same source as About; throttled so switching tabs within 30 s reuses ShellState.sysinfo.
    Process {
        running: !ShellState.sysinfoAt || Date.now() - ShellState.sysinfoAt > 30000
        command: [Quickshell.shellDir + "/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                for (const l of text.split("\n").filter(Boolean)) { const [k, v] = l.split("\t"); o[k] = v; }
                ShellState.sysinfo = o;
                ShellState.sysinfoAt = Date.now();
            }
        }
    }
    readonly property var info: ShellState.sysinfo
    onWallpaperChanged: preview.made = false

    FileView {
        path: page.home + "/.cache/rei/current_wallpaper"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: page.wallpaper = text().trim()
    }
    FileView {
        path: page.home + "/.cache/rei/mode"
        printErrors: false
        onLoaded: page.mode = text().trim() || "dark"
    }
    FileView {
        path: page.home + "/.cache/rei/scheme"
        printErrors: false
        onLoaded: page.scheme = text().trim() || "scheme-content"
    }

    component Level: RowLayout {
        id: lvl
        property string icon
        property real value
        signal moved(real v)
        signal iconClicked()
        Layout.fillWidth: true
        spacing: 12
        Symbol {
            icon: lvl.icon
            color: Theme.fgVariant
            font.pixelSize: 18
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: lvl.iconClicked() }
        }
        Slider { Layout.fillWidth: true; value: lvl.value; onMoved: v => lvl.moved(v) }
        BarText {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: Math.round(lvl.value * 100) + "%"
            font.pixelSize: 11
            color: Theme.fgVariant
        }
    }

    // --- Look ---
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            // The 400x225 thumbnail, never the full-size file. Click to choose another.
            Rectangle {
                implicitWidth: 224
                implicitHeight: 126
                radius: Theme.rSmall
                clip: true
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                Image {
                    id: preview
                    property bool made: false
                    function thumb() { return page.wallpaper ? "file://" + page.home + "/.cache/rei/thumbs/" + Qt.md5(page.wallpaper) + ".jpg" : ""; }
                    anchors.fill: parent
                    source: thumb()
                    sourceSize: Qt.size(width, height)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    // Set from a terminal, so never thumbnailed: make just this one.
                    onStatusChanged: if (status === Image.Error && !made) { made = true; makeThumb.running = true; }
                }
                Process {
                    id: makeThumb
                    command: [Quickshell.shellDir + "/scripts/thumbs.sh", page.wallpaper]
                    onExited: { preview.source = ""; preview.source = Qt.binding(preview.thumb); }
                }
                Rectangle {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                    implicitWidth: changeText.implicitWidth + 22
                    implicitHeight: 26
                    radius: 13
                    color: Theme.primary
                    BarText { id: changeText; anchors.centerIn: parent; text: "Change"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgOnPrimary }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openPicker() }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                BarText {
                    Layout.fillWidth: true
                    text: page.wallpaper.split("/").pop() || "No wallpaper set"
                    font.weight: Font.DemiBold
                    elide: Text.ElideMiddle
                    textFormat: Text.PlainText
                }
                Segmented {
                    Layout.fillWidth: true
                    current: page.mode
                    options: [{ value: "dark", label: "Dark", icon: "moon" }, { value: "light", label: "Light", icon: "sun" }]
                    onSelected: v => { page.mode = v; page.retheme("--mode", v); }
                }
                Segmented {
                    Layout.fillWidth: true
                    current: page.scheme
                    options: [
                        { value: "scheme-content", label: "Wallpaper" },
                        { value: "scheme-fidelity", label: "Fidelity" },
                        { value: "scheme-tonal-spot", label: "Tonal" },
                        { value: "scheme-expressive", label: "Expressive" },
                        { value: "scheme-monochrome", label: "Mono" }
                    ]
                    onSelected: v => { page.scheme = v; page.retheme("--scheme", v); }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        // --- Sound, screen and power ---
        Card {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            spacing: 12
            Level {
                icon: page.sink?.audio.muted ? "volume-off" : "volume"
                value: page.sink?.audio.volume ?? 0
                onMoved: v => { if (page.sink) page.sink.audio.volume = v; }
                onIconClicked: if (page.sink) page.sink.audio.muted = !page.sink.audio.muted
            }
            Level {
                visible: Brightness.device !== ""
                icon: "sun"
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.outlineVariant
            }
            Segmented {
                Layout.fillWidth: true
                current: PowerProfiles.profile
                options: [
                    { value: PowerProfile.PowerSaver, label: "Saver", icon: "leaf" },
                    { value: PowerProfile.Balanced, label: "Balanced", icon: "scale" },
                    ...(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Perf", icon: "gauge" }] : [])
                ]
                onSelected: v => PowerProfiles.profile = v
            }
        }

        // --- Screen time; click for the week ---
        Card {
            visible: Prefs.screenTime
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                BarText { Layout.fillWidth: true; text: "Screen time today"; font.pixelSize: 11; color: Theme.fgVariant }
                Symbol {
                    icon: "info-circle"
                    font.pixelSize: 15
                    color: infoArea.containsMouse ? Theme.primary : Theme.fgVariant
                    MouseArea { id: infoArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.settingsTab = 6 }
                }
            }
            BarText { text: page.duration(ScreenTime.todayData.total); font.pixelSize: 26; font.weight: Font.DemiBold }
            Repeater {
                model: page.topApps
                ColumnLayout {
                    id: app
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        BarText { Layout.fillWidth: true; text: page.appName(app.modelData.id); font.pixelSize: 11; elide: Text.ElideRight; textFormat: Text.PlainText }
                        BarText { text: page.duration(app.modelData.s); font.pixelSize: 11; color: Theme.fgVariant }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 3
                        radius: 2
                        color: Theme.surfaceAlt
                        Rectangle {
                            width: parent.width * app.modelData.s / Math.max(1, page.topApps[0].s)
                            height: parent.height
                            radius: 2
                            color: Theme.primary
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }

    UpdatesCard {}

    // This machine at a glance; About has the rest.
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 20
            Repeater {
                model: [["Memory", page.info.Memory, page.info["Memory%"]], ["Disk", page.info.Disk, page.info["Disk%"]], ["Uptime", page.info.Uptime, -1]]
                ColumnLayout {
                    id: meter
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        BarText { Layout.fillWidth: true; text: meter.modelData[0]; font.pixelSize: 11; color: Theme.fgVariant }
                        BarText { text: meter.modelData[1] ?? "\u2013"; font.pixelSize: 11; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: meter.modelData[2] < 0 ? "transparent" : Theme.surfaceAlt
                        Rectangle {
                            visible: meter.modelData[2] >= 0
                            width: parent.width * Math.min(1, Number(meter.modelData[2] ?? 0))
                            height: parent.height
                            radius: 2
                            color: Number(meter.modelData[2]) > 0.85 ? Theme.error : Theme.primary
                        }
                    }
                }
            }
        }
    }

    // Your own Hyprland files (hyprland.lua, windowrules.lua, autostart.lua; rei updates never touch
    // them), opened in the file manager. Settings closes: it would cover the window.
    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: overridesRow.implicitWidth
        implicitHeight: overridesRow.implicitHeight + 8
        opacity: overridesArea.containsMouse ? 1 : 0.7
        RowLayout {
            id: overridesRow
            anchors.centerIn: parent
            spacing: 6
            Symbol { icon: "folder"; font.pixelSize: 14; color: Theme.fgVariant }
            BarText { text: "Edit your overrides in ~/.config/rei"; font.pixelSize: 11; color: Theme.fgVariant }
        }
        MouseArea {
            id: overridesArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                ShellState.settingsOpen = false;
                Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/rei" && chmod 700 "$HOME/.config/rei" && exec "$1" -- xdg-open "$HOME/.config/rei"',
                    "sh", Quickshell.shellDir + "/scripts/launch.sh"]);
            }
        }
    }
}
