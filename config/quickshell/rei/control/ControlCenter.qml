import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs
import qs.bar
import qs.notifs
import qs.services

// Loaded only while ShellState.controlCenterOpen (see shell.qml).
PanelWindow {
    id: win

    anchors { top: true; right: true }
    margins { top: 4; right: 5 }
    exclusiveZone: 0
    implicitWidth: 400
    implicitHeight: panel.implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "rei-control"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    // Esc closes the Wi-Fi/Bluetooth sheet first, then the panel.
    Shortcut { sequence: "Escape"; onActivated: win.view ? win.view = "" : ShellState.closeControlCenter() }

    HyprlandFocusGrab {
        active: true
        windows: [win]
        onCleared: ShellState.closeControlCenter()
    }

    // --- Toggle state (read once on open, then tracked locally / via services) ---
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNet: wifiDev?.networks.values.find(n => n.connected) ?? null
    readonly property var bt: Bluetooth.defaultAdapter
    property bool nightLight: false
    property string vpn: "none" // "<backend> on|off" from scripts/vpn.sh
    readonly property bool vpnOn: vpn.endsWith(" on")

    property string view: "" // "", "wifi", "bt": detail views replace the main page
    property int tab: 0 // 0 controls, 1 notifications
    property bool pickSink: false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    function sinkName(n) { return n ? (n.description || n.nickname || n.name) : "No output"; }
    Shortcut { sequence: "Tab"; enabled: win.view === ""; onActivated: win.tab = 1 - win.tab }

    function run(cmd) {
        Quickshell.execDetached(cmd);
        ShellState.closeControlCenter();
    }
    // Reload Hyprland's config and restart the shell (this sh outlives the old shell), then toast once
    // the new shell owns the notification service again.
    function reloadAll() {
        run(["sh", "-c", 'hyprctl reload >/dev/null; "$1" --restart & '
            + 'for i in 1 2 3 4 5 6 7 8 9 10; do sleep 0.5; '
            + 'busctl --user status org.freedesktop.Notifications 2>/dev/null | grep -q "^PID=$!" && break; done; '
            + 'notify-send -a rei -e -i view-refresh -h boolean:suppress-sound:true "Reloaded" "Hyprland and the shell were reloaded"',
            "sh", Quickshell.shellDir + "/scripts/shell.sh"]);
    }

    Process {
        running: true
        command: ["pgrep", "-u", Quickshell.env("USER"), "-x", "hyprsunset"]
        onExited: code => win.nightLight = code === 0
    }
    // Uptime, read once on open.
    property string uptime: ""
    FileView {
        path: "/proc/uptime"
        onLoaded: {
            const s = Math.floor(Number(text().split(" ")[0])), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            win.uptime = (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
        }
    }
    Process {
        id: vpnProc
        running: true
        command: [Quickshell.shellDir + "/scripts/vpn.sh", "status"]
        stdout: StdioCollector { onStreamFinished: win.vpn = text.trim() || win.vpn }
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }

    FileView { id: hostFile; path: "/etc/hostname"; printErrors: false }

    // Round icon button for the header.
    component HeaderButton: Rectangle {
        id: hb
        property string icon // Tabler name (IconFont.qml)
        signal clicked()
        implicitWidth: 36
        implicitHeight: 36
        radius: 18
        color: hbArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        Symbol { anchors.centerIn: parent; icon: hb.icon; font.pixelSize: 20 }
        MouseArea {
            id: hbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hb.clicked()
        }
    }

    component Card: Rectangle {
        default property alias content: cardBody.data
        Layout.fillWidth: true
        implicitHeight: cardBody.implicitHeight + 24
        radius: Theme.rNormal
        color: Theme.layer1
        ColumnLayout {
            id: cardBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 10
        }
    }
    component Caption: BarText {
        font.pixelSize: 9
        font.bold: true
        font.letterSpacing: 1
        color: Theme.outline
    }
    component Usage: ColumnLayout {
        id: usage
        property string label
        property string value
        property real frac: 0
        Layout.fillWidth: true
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            BarText { Layout.fillWidth: true; text: usage.label; font.pixelSize: 11 }
            BarText { text: usage.value; font.pixelSize: 11; font.bold: true; font.features: { "tnum": 1 } }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Theme.surfaceAlt
            Rectangle { width: parent.width * Math.max(0, Math.min(1, usage.frac)); height: 4; radius: 2; color: Theme.primary }
        }
    }

    Rectangle {
        id: panel
        width: parent.width
        implicitHeight: content.implicitHeight + 28
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant
        focus: true

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            // --- Header: avatar, name@host and session buttons ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Avatar { size: 40; Layout.rightMargin: 4 }
                ColumnLayout {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    spacing: 0
                    BarText {
                        text: Prefs.displayName || Quickshell.env("USER")
                        font.pixelSize: 15
                        font.bold: true
                    }
                    BarText {
                        text: hostFile.text().trim() + "  ·  up " + win.uptime
                        font.pixelSize: 10
                        color: Theme.fgVariant
                    }
                }
                Item { Layout.fillWidth: true }
                HeaderButton { icon: "refresh"; onClicked: win.reloadAll() } // Hyprland + shell
                HeaderButton { icon: "settings"; onClicked: ShellState.openSettings() }
                HeaderButton { icon: "lock"; onClicked: win.run(["loginctl", "lock-session"]) }
                HeaderButton {
                    icon: "power"
                    onClicked: win.run([Quickshell.env("HOME") + "/.config/wlogout/menu.sh"])
                }
            }

            Segmented {
                Layout.fillWidth: true
                current: win.tab
                options: [
                    { value: 0, label: "Controls" },
                    { value: 1, label: "Notifications" + (NotificationManager.history.length ? "  ·  " + NotificationManager.history.length : "") }
                ]
                onSelected: v => win.tab = v
            }

            // Both pages share the height of the controls, so switching tabs does not resize the panel.
            Item {
                Layout.fillWidth: true
                implicitHeight: controls.implicitHeight

            ColumnLayout {
                id: controls
                width: parent.width
                spacing: 10
                opacity: win.tab === 0 ? 1 : 0 // not `visible`: the layout must keep its height
                enabled: win.tab === 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8
                uniformCellWidths: true

                Tile {
                    icon: !Networking.wifiEnabled ? "wifi-off" : !win.wifiNet ? "wifi-0" : ["wifi-1", "wifi-2", "wifi"][Math.min(2, Math.floor(win.wifiNet.signalStrength * 3))]
                    label: win.wifiNet?.name ?? "Wi-Fi"
                    status: !Networking.wifiEnabled ? "Off" : win.wifiNet ? "Connected" : "Not connected"
                    active: Networking.wifiEnabled
                    more: true
                    onMoreClicked: win.view = "wifi"
                    onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", Networking.wifiEnabled ? "off" : "on"])
                }
                Tile {
                    readonly property var connected: win.bt?.devices.values.find(d => d.connected) ?? null
                    icon: !win.bt?.enabled ? "bluetooth-off" : connected ? "bluetooth-connected" : "bluetooth"
                    label: connected ? (connected.name || connected.deviceName) : "Bluetooth"
                    status: !win.bt?.enabled ? "Off" : !connected ? "On"
                        : "Connected" + (connected.batteryAvailable ? "  ·  " + Math.round(connected.battery * 100) + "%" : "")
                    active: win.bt?.enabled ?? false
                    more: true
                    onMoreClicked: win.view = "bt"
                    onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
                }
                Tile {
                    icon: win.vpn.startsWith("warp") ? "brand-cloudflare" : "shield-lock"
                    label: win.vpn.startsWith("warp") ? "WARP" : win.vpn.startsWith("tailscale") ? "Tailscale" : "VPN"
                    status: win.vpn === "none" ? "Not installed" : win.vpnOn ? "On" : "Off"
                    active: win.vpnOn
                    onClicked: {
                        if (win.vpn === "none" || vpnProc.running) return;
                        vpnProc.command = [Quickshell.shellDir + "/scripts/vpn.sh", "toggle"];
                        vpnProc.running = true;
                    }
                }
                Tile {
                    icon: "mug"
                    label: "Stay awake"
                    status: Caffeine.active ? "On" : "Off"
                    active: Caffeine.active
                    onClicked: Caffeine.active = !Caffeine.active
                }
                Tile {
                    icon: "moon"
                    label: "Night light"
                    status: win.nightLight ? "On" : "Off"
                    active: win.nightLight
                    onClicked: {
                        if (win.nightLight) Quickshell.execDetached(["pkill", "-u", Quickshell.env("USER"), "-x", "hyprsunset"]);
                        else Quickshell.execDetached(["hyprsunset", "-t", "4500"]);
                        win.nightLight = !win.nightLight;
                    }
                }
                Tile {
                    icon: NotificationManager.dndEnabled ? "bell-off" : "bell"
                    label: "Silent"
                    status: NotificationManager.dndEnabled ? "On" : "Off"
                    active: NotificationManager.dndEnabled
                    onClicked: NotificationManager.dndEnabled = !NotificationManager.dndEnabled
                }
            }

            Card {
            // --- Sliders ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Symbol {
                    readonly property real v: win.sink?.audio?.volume ?? 0
                    icon: win.sink?.audio?.muted ? "volume-off" : v < 0.01 ? "volume-3" : v < 0.5 ? "volume-2" : "volume"
                    fill: true
                    font.pixelSize: 22
                    Layout.preferredWidth: 22
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
                    }
                }
                Slider {
                    Layout.fillWidth: true
                    value: win.sink?.audio?.volume ?? 0
                    onMoved: v => { if (win.sink?.audio) win.sink.audio.volume = v; }
                }
                BarText {
                    text: Math.round((win.sink?.audio?.volume ?? 0) * 100) + "%"
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                visible: Brightness.device !== ""
                Symbol {
                    icon: "sun"
                    fill: true
                    font.pixelSize: 22
                    Layout.preferredWidth: 22
                }
                Slider {
                    id: brightSlider
                    Layout.fillWidth: true
                    // Show the drag target while dragging; sysfs catches up a moment later.
                    value: Brightness.pending >= 0 && pressedRecently ? Brightness.pending : Brightness.value
                    property bool pressedRecently: false
                    onMoved: v => { pressedRecently = true; Brightness.set(v); }
                    onReleased: settle.restart()
                    Timer { id: settle; interval: 300; onTriggered: brightSlider.pressedRecently = false }
                }
                BarText {
                    text: Math.round(brightSlider.value * 100) + "%"
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                }
            }
            }

            Card {
                Caption { text: "POWER MODE" }
                Segmented {
                    Layout.fillWidth: true
                    current: PowerProfiles.profile
                    options: [
                        { value: PowerProfile.PowerSaver, label: "Saver", icon: "leaf" },
                        { value: PowerProfile.Balanced, label: "Balanced", icon: "scale" },
                        ...(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Performance", icon: "gauge" }] : [])
                    ]
                    onSelected: v => PowerProfiles.profile = v
                }
            }

            MediaCard { Layout.fillWidth: true }

            Card {
                Caption { text: "OUTPUT DEVICE" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Symbol { icon: "volume"; font.pixelSize: 18 }
                    BarText { Layout.fillWidth: true; text: win.sinkName(win.sink); textFormat: Text.PlainText; font.bold: true; elide: Text.ElideRight }
                    Symbol {
                        visible: win.sinks.length > 1
                        icon: "chevron-right"
                        rotation: win.pickSink ? 90 : 0
                        font.pixelSize: 16
                        color: Theme.fgVariant
                    }
                    TapHandler { onTapped: win.pickSink = !win.pickSink && win.sinks.length > 1 }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
                Repeater {
                    model: win.pickSink ? win.sinks.filter(n => n !== win.sink) : []
                    BarText {
                        required property var modelData
                        Layout.fillWidth: true
                        leftPadding: 28
                        text: win.sinkName(modelData)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.fgVariant
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Pipewire.preferredDefaultAudioSink = parent.modelData; win.pickSink = false; }
                        }
                    }
                }
            }

            Card {
                Caption { text: "SYSTEM" }
                Usage {
                    label: "CPU"
                    frac: Resources.cpu
                    value: Math.round(Resources.cpu * 100) + "%" + (isNaN(Resources.temp) ? "" : "  ·  " + Math.round(Resources.temp) + " °C")
                }
                Usage {
                    label: "Memory"
                    frac: Resources.mem
                    value: (Resources.memUsed / 1048576).toFixed(1) + " / " + (Resources.memTotal / 1048576).toFixed(1) + " GB"
                }
            }
            }

            // --- Notification history ---
            ColumnLayout {
                anchors.fill: parent
                visible: win.tab === 1
                spacing: 8

                BarText {
                    Layout.alignment: Qt.AlignRight
                    visible: NotificationManager.history.length > 0
                    text: "Clear all"
                    color: Theme.primary
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationManager.clearHistory()
                    }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: NotificationManager.history
                    delegate: HistoryItem {}
                    BarText {
                        anchors.centerIn: parent
                        visible: NotificationManager.history.length === 0
                        text: "No notifications"
                        color: Theme.outline
                    }
                }
            }
            }
        }

        // Wi-Fi / Bluetooth sheet over the panel: Esc closes it, a second Esc closes the panel.
        Rectangle {
            anchors.fill: parent
            visible: win.view !== ""
            radius: Theme.rLarge
            color: Qt.alpha(Theme.barBg, 0.6)
            MouseArea { anchors.fill: parent; onClicked: win.view = "" } // click outside the sheet

            Rectangle {
                id: sheet
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8; topMargin: 64 }
                height: sheetContent.implicitHeight + 28
                radius: Theme.rLarge - 4
                color: Theme.bg
                border.width: 1
                border.color: Theme.outlineVariant
                opacity: win.view !== "" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                MouseArea { anchors.fill: parent } // swallow clicks

                Loader {
                    id: sheetContent
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    active: win.view !== ""
                    sourceComponent: win.view === "wifi" ? wifiView : btView
                }
            }
        }
    }

    Component { id: wifiView; WifiView { device: win.wifiDev; onBack: win.view = "" } }
    Component { id: btView; BluetoothView { onBack: win.view = "" } }
}
