import QtQuick
import QtQuick.Controls as QQC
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
        active: !ShellState.takingScreenshot
        windows: [win]
        onCleared: if (!ShellState.takingScreenshot) ShellState.closeControlCenter()
    }

    // --- Toggle state (read once on open, then tracked locally / via services) ---
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNet: wifiDev?.networks.values.find(n => n.connected) ?? null
    readonly property var bt: Bluetooth.defaultAdapter
    property bool nightLight: false
    property string vpn: "" // "<backend> on|off", "none" when neither backend is installed; empty until checked
    readonly property bool vpnOn: vpn.endsWith(" on")

    property string view: "" // "", "wifi", "bt", "audio": detail views replace the main page

    // Notifications grouped by app, apps ordered by their newest; the first of each group carries
    // the app header (HistoryItem). `now` ticks while the panel is open, for "5m ago" times.
    readonly property var groupedHistory: {
        const order = [], by = {};
        for (const h of NotificationManager.history) {
            if (!by[h.appName]) { by[h.appName] = []; order.push(h.appName); }
            by[h.appName].push(h);
        }
        return order.reduce((all, app) => all.concat(by[app].map((h, i) => Object.assign({}, h, { first: i === 0, groupSize: by[app].length }))), []);
    }
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: win.now = Date.now() }

    function run(cmd) {
        Quickshell.execDetached(cmd);
        ShellState.closeControlCenter();
    }
    // Reload Hyprland's config and restart the shell (shell.sh --restart sends the Reloaded toast).
    function reloadAll() {
        run(["sh", "-c", 'hyprctl reload >/dev/null; exec "$1" --restart', "sh", Quickshell.shellDir + "/scripts/shell.sh"]);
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
        stdout: StdioCollector { onStreamFinished: win.vpn = text.trim() || "none" }
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }

    FileView { id: hostFile; path: "/etc/hostname"; printErrors: false }

    // Round icon button for the header.
    component HeaderButton: Rectangle {
        id: hb
        property string icon // Tabler name (IconFont.qml)
        property string tip: ""
        signal clicked()
        implicitWidth: 36
        implicitHeight: 36
        radius: 18
        color: hbArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: Theme.anim } }
        Symbol { anchors.centerIn: parent; icon: hb.icon; font.pixelSize: 18; color: Theme.fgVariant }
        MouseArea {
            id: hbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hb.clicked()
            QQC.ToolTip {
                visible: hbArea.containsMouse && hb.tip !== ""
                delay: 400
                text: hb.tip
                contentItem: BarText { text: hb.tip; font.pixelSize: 11 }
                background: Rectangle {
                    color: Theme.barBg
                    radius: 6
                    border.width: 1
                    border.color: Theme.outlineVariant
                }
            }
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
                Avatar { size: 38; Layout.rightMargin: 4 }
                ColumnLayout {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    spacing: 0
                    BarText {
                        text: Prefs.displayName || Quickshell.env("USER")
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    BarText {
                        text: hostFile.text().trim() + "  ·  up " + win.uptime
                        font.pixelSize: 10
                        color: Theme.fgVariant
                    }
                }
                Item { Layout.fillWidth: true }
                HeaderButton { icon: "refresh"; tip: "Reload Hyprland & shell"; onClicked: win.reloadAll() }
                HeaderButton { icon: "settings"; tip: "Settings"; onClicked: ShellState.openSettings() }
                HeaderButton { icon: "lock"; tip: "Lock screen"; onClicked: win.run(["loginctl", "lock-session"]) }
                HeaderButton {
                    icon: "power"
                    tip: "Power menu"
                    onClicked: { ShellState.closeControlCenter(); ShellState.sessionOpen = true; }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.outlineVariant
            }

            BarText {
                Layout.fillWidth: true
                text: "QUICK SETTINGS"
                font.pixelSize: 10
                font.letterSpacing: 1.5
                font.weight: Font.DemiBold
                color: Theme.fgVariant
            }

            GridLayout {
                Layout.fillWidth: true
                columns: Prefs.compactToggles ? 3 : 2
                rowSpacing: 8
                columnSpacing: 8

                Tile {
                    compact: Prefs.compactToggles
                    icon: !Networking.wifiEnabled ? "wifi-off" : !win.wifiNet ? "wifi-0" : ["wifi-1", "wifi-2", "wifi"][Math.min(2, Math.floor(win.wifiNet.signalStrength * 3))]
                    label: win.wifiNet?.name ?? "Wi-Fi"
                    sublabel: !Networking.wifiEnabled ? "Off" : win.wifiNet ? "Connected" : "Not connected"
                    active: Networking.wifiEnabled
                    more: true
                    onMoreClicked: win.view = "wifi"
                    onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", Networking.wifiEnabled ? "off" : "on"])
                }
                Tile {
                    compact: Prefs.compactToggles
                    readonly property var connected: win.bt?.devices.values.find(d => d.connected) ?? null
                    readonly property string bat: connected?.batteryAvailable ? Math.round(connected.battery * 100) + "%" : ""
                    icon: !win.bt?.enabled ? "bluetooth-off" : connected ? "bluetooth-connected" : "bluetooth"
                    label: connected ? (connected.name || connected.deviceName) : "Bluetooth"
                    sublabel: !win.bt ? "Unavailable" : !win.bt.enabled ? "Off" : connected ? (bat ? "Connected · " + bat : "Connected") : "Not connected"
                    enabled: win.bt !== null
                    active: win.bt?.enabled ?? false
                    more: true
                    onMoreClicked: win.view = "bt"
                    onClicked: if (win.bt) {
                        if (!win.bt.enabled) Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
                        win.bt.enabled = !win.bt.enabled;
                    }
                }
                Tile {
                    compact: Prefs.compactToggles
                    // No warp-cli/tailscale installed: no working control, so hide the tile
                    // (the empty state shows it until the status check answers, then it settles).
                    visible: win.vpn !== "none"
                    icon: win.vpn.startsWith("warp") ? "brand-cloudflare" : "shield-lock"
                    label: win.vpn.startsWith("warp") ? "WARP" : win.vpn.startsWith("tailscale") ? "Tailscale" : "VPN"
                    sublabel: win.vpn === "" ? "Checking…" : win.vpnOn ? "On" : "Off"
                    enabled: win.vpn !== "none" && !vpnProc.running
                    active: win.vpnOn
                    onClicked: {
                        if (win.vpn === "none" || vpnProc.running) return;
                        vpnProc.command = [Quickshell.shellDir + "/scripts/vpn.sh", "toggle"];
                        vpnProc.running = true;
                    }
                }
                Tile {
                    compact: Prefs.compactToggles
                    icon: "mug"
                    label: "Stay awake"
                    sublabel: Caffeine.active ? "On" : "Off"
                    active: Caffeine.active
                    onClicked: Caffeine.active = !Caffeine.active
                }
                Tile {
                    compact: Prefs.compactToggles
                    icon: "moon"
                    label: "Night Light"
                    sublabel: win.nightLight ? "On" : "Off"
                    active: win.nightLight
                    onClicked: {
                        if (win.nightLight) Quickshell.execDetached(["pkill", "-u", Quickshell.env("USER"), "-x", "hyprsunset"]);
                        else Quickshell.execDetached(["hyprsunset", "-t", "4500"]);
                        win.nightLight = !win.nightLight;
                    }
                }
                Tile {
                    compact: Prefs.compactToggles
                    icon: NotificationManager.dndEnabled ? "bell-off" : "bell"
                    label: "Do Not Disturb"
                    sublabel: NotificationManager.dndEnabled ? "On" : "Off"
                    active: NotificationManager.dndEnabled
                    onClicked: Prefs.dnd = !Prefs.dnd
                }
            }

            Segmented {
                Layout.fillWidth: true
                current: PowerProfiles.profile
                options: [
                    { value: PowerProfile.PowerSaver, label: "Saver" },
                    { value: PowerProfile.Balanced, label: "Balanced" },
                    ...(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Performance" }] : [])
                ]
                onSelected: v => PowerProfiles.profile = v
            }

            // --- Volume & Brightness: unified card ---
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: sliderCol.implicitHeight + 24
                radius: Theme.rNormal
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant

                ColumnLayout {
                    id: sliderCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Symbol {
                            readonly property real v: win.sink?.audio?.volume ?? 0
                            icon: win.sink?.audio?.muted ? "volume-off" : v < 0.01 ? "volume-3" : v < 0.5 ? "volume-2" : "volume"
                            fill: true
                            font.pixelSize: 20
                            color: Theme.fgVariant
                            Layout.preferredWidth: 20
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
                            font.pixelSize: 12
                            Layout.preferredWidth: 36
                            horizontalAlignment: Text.AlignRight
                        }
                        Symbol {
                            icon: "chevron-right"
                            font.pixelSize: 16
                            color: mixerArea.containsMouse ? Theme.fg : Theme.fgVariant
                            MouseArea {
                                id: mixerArea
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.view = "audio"
                                QQC.ToolTip {
                                    visible: mixerArea.containsMouse
                                    delay: 400
                                    text: "Audio mixer"
                                    contentItem: BarText { text: "Audio mixer"; font.pixelSize: 11 }
                                    background: Rectangle {
                                        color: Theme.barBg
                                        radius: 6
                                        border.width: 1
                                        border.color: Theme.outlineVariant
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: Brightness.device !== ""
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Theme.outlineVariant
                    }

                    RowLayout {
                        visible: Brightness.device !== ""
                        Layout.fillWidth: true
                        spacing: 12
                        Symbol {
                            icon: "sun"
                            fill: true
                            font.pixelSize: 20
                            color: Theme.fgVariant
                            Layout.preferredWidth: 20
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
                            font.pixelSize: 12
                            Layout.preferredWidth: 36
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }

            MediaCard {}

            // --- Notification history ---
            // Header: title, Do Not Disturb pill, Clear all.
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                BarText {
                    Layout.fillWidth: true
                    text: "NOTIFICATIONS"
                    font.pixelSize: 10
                    font.letterSpacing: 1.5
                    font.weight: Font.DemiBold
                    color: Theme.fgVariant
                }
                Pill {
                    interactive: true
                    implicitHeight: 22
                    padding: 10
                    rowSpacing: 4
                    border.width: Prefs.dnd ? 0 : 1
                    border.color: Theme.outlineVariant
                    color: Prefs.dnd ? Theme.primary : hovered ? Theme.surfaceAlt : Theme.surface
                    onClicked: Prefs.dnd = !Prefs.dnd
                    BarText { text: "DND"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Prefs.dnd ? Theme.fgOnPrimary : Theme.fgVariant }
                }
                Pill {
                    visible: NotificationManager.history.length > 0
                    interactive: true
                    implicitHeight: 22
                    padding: 10
                    rowSpacing: 4
                    border.width: 1
                    border.color: Theme.outlineVariant
                    color: hovered ? Theme.surfaceAlt : Theme.surface
                    onClicked: NotificationManager.clearHistory()
                    Symbol { icon: "clear-all"; font.pixelSize: 13; color: Theme.fgVariant }
                    BarText { text: "Clear all"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.fgVariant }
                }
            }

            Rectangle {
                visible: NotificationManager.history.length === 0
                Layout.fillWidth: true
                implicitHeight: 96
                radius: Theme.rNormal
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Symbol {
                        icon: "bell-off"
                        font.pixelSize: 22
                        color: Theme.outline
                        Layout.alignment: Qt.AlignHCenter
                    }
                    BarText {
                        text: "No notifications"
                        font.pixelSize: 12
                        color: Theme.outline
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }

            ListView {
                visible: count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 320)
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: win.groupedHistory
                delegate: HistoryItem { now: win.now }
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
                    sourceComponent: win.view === "wifi" ? wifiView : win.view === "bt" ? btView : audioView
                }
            }
        }
    }

    Component { id: wifiView; WifiView { device: win.wifiDev; onBack: win.view = "" } }
    Component { id: btView; BluetoothView { onBack: win.view = "" } }
    Component { id: audioView; AudioView { onBack: win.view = "" } }
}
