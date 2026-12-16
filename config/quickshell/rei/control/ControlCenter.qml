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
    margins { top: 0; right: 0 }
    exclusiveZone: 0
    implicitWidth: 448
    implicitHeight: Math.min(content.implicitHeight + 62, (screen?.height ?? 900) - Theme.barHeight - 32)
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
    Process {
        id: vpnProc
        running: true
        command: [Quickshell.shellDir + "/scripts/vpn.sh", "status"]
        stdout: StdioCollector { onStreamFinished: win.vpn = text.trim() || "none" }
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // The fill begins with the icon and ends before the numeric readout.
    component Level: Rectangle {
        id: level
        required property string icon
        required property real value
        property bool muteButton: false
        signal moved(real v)
        signal released()
        Layout.fillWidth: true
        implicitHeight: 48
        radius: height / 2
        color: Theme.surfaceAlt

        Rectangle {
            width: 48 + track.visualPosition * track.width
            height: parent.height
            radius: track.pressed ? 16 : height / 2
            color: Theme.primary
            Behavior on radius { NumberAnimation { duration: Theme.anim } }
            Behavior on width {
                enabled: !track.pressed
                NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic }
            }
        }
        Symbol {
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            icon: level.icon
            color: Theme.fgOnPrimary
            font.pixelSize: 22
            MouseArea {
                enabled: level.muteButton
                anchors.centerIn: parent
                width: 46
                height: 46
                cursorShape: Qt.PointingHandCursor
                onClicked: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
            }
        }
        QQC.Slider {
            id: track
            anchors { fill: parent; leftMargin: 48; rightMargin: 58 }
            padding: 0
            value: Math.min(1, level.value)
            background: null
            handle: null
            wheelEnabled: false
            onMoved: level.moved(value)
            onPressedChanged: if (!pressed) level.released()
        }
        WheelHandler {
            onWheel: event => {
                level.moved(Math.max(0, Math.min(1, level.value + event.angleDelta.y / 2400)));
                level.released();
            }
        }
        BarText {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: Math.round((track.pressed ? track.value : level.value) * 100) + "%"
            font.weight: Font.Medium
            font.pixelSize: 13
        }
    }

    // Round icon button for the header.
    component HeaderButton: Rectangle {
        id: hb
        property string icon // Tabler name (IconFont.qml)
        property string tip: ""
        signal clicked()
        implicitWidth: 40
        implicitHeight: 40
        radius: 20
        scale: hbArea.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        color: hbArea.containsMouse ? Theme.surfaceAlt : icon === "power" ? Theme.primaryContainer : Theme.surface
        Behavior on color { ColorAnimation { duration: Theme.anim } }
        Symbol { anchors.centerIn: parent; icon: hb.icon; font.pixelSize: 20; color: hb.icon === "power" && !hbArea.containsMouse ? Theme.fgOnPrimaryContainer : Theme.fg }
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
        anchors.fill: parent
        anchors.margins: 11
        Elevation { corner: panel.radius; spread: 10 }
        radius: 36
        color: Theme.bg
        focus: true
        transformOrigin: Item.TopRight
        NumberAnimation on scale { from: 0.94; to: 1; duration: Theme.settle; easing.type: Easing.OutCubic }
        NumberAnimation on opacity { from: 0; to: 1; duration: Theme.anim }

        Flickable {
            anchors.fill: parent
            anchors.margins: 20
            enabled: !scrim.visible
            clip: true
            contentWidth: width
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                anchors { left: parent.left; right: parent.right; top: parent.top }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 4
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        BarText {
                            text: Qt.formatDateTime(clock.date, "h:mm AP")
                            font.pixelSize: 29
                            font.weight: Font.Medium
                        }
                        BarText {
                            Layout.maximumWidth: 278
                            elide: Text.ElideRight
                            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                            color: Theme.primary
                        }
                    }
                    Item { Layout.fillWidth: true }
                    HeaderButton { icon: "settings"; tip: "Settings"; onClicked: ShellState.openSettings() }
                    HeaderButton {
                        icon: "power"
                        tip: "Power menu"
                        onClicked: { ShellState.closeControlCenter(); ShellState.sessionOpen = true; }
                    }
                }

                Level {
                    id: brightness
                    visible: Brightness.device !== ""
                    icon: "sun"
                    property bool pending: false
                    value: Brightness.pending >= 0 && pending ? Brightness.pending : Brightness.value
                    onMoved: v => { settle.stop(); pending = true; Brightness.set(v); }
                    onReleased: settle.restart()
                    Timer { id: settle; interval: 300; onTriggered: brightness.pending = false }
                }

                GridLayout {
                    uniformCellWidths: true
                    Layout.fillWidth: true
                    columns: Prefs.compactToggles ? 3 : 2
                    rowSpacing: 10
                    columnSpacing: 10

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
                        onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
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

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Level {
                        readonly property var audio: win.sink?.audio
                        value: audio?.volume ?? 0
                        icon: audio?.muted ? "volume-off" : value < 0.01 ? "volume-3" : value < 0.5 ? "volume-2" : "volume"
                        muteButton: true
                        onMoved: v => { if (audio) audio.volume = v; }
                    }
                    HeaderButton {
                        icon: "chevron-right"
                        tip: "Audio mixer"
                        implicitHeight: 48
                        implicitWidth: 48
                        radius: 24
                        onClicked: win.view = "audio"
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Segmented {
                        Layout.fillWidth: true
                        border.width: 0
                        implicitHeight: 40
                        current: PowerProfiles.profile
                        options: [
                            { value: PowerProfile.PowerSaver, label: "Saver" },
                            { value: PowerProfile.Balanced, label: "Balanced" },
                            ...(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Performance" }] : [])
                        ]
                        onSelected: v => PowerProfiles.profile = v
                    }
                    HeaderButton { icon: "refresh"; tip: "Reload Hyprland & shell"; onClicked: win.reloadAll() }
                    HeaderButton { icon: "lock"; tip: "Lock screen"; onClicked: win.run(["loginctl", "lock-session"]) }
                }

                MediaCard {}

                // --- Notification history ---
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    BarText {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        text: "Notifications"
                        font.pixelSize: 17
                        font.weight: Font.Medium
                    }
                    Pill {
                        visible: NotificationManager.history.length > 0
                        interactive: true
                        implicitHeight: 30
                        padding: 10
                        rowSpacing: 4
                        color: hovered ? Theme.surfaceAlt : Theme.surface
                        onClicked: NotificationManager.clearHistory()
                        Symbol { icon: "clear-all"; font.pixelSize: 13; color: Theme.fgVariant }
                        BarText { text: "Clear all"; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgVariant }
                    }
                }

                BarText {
                    visible: NotificationManager.history.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 8
                    text: NotificationManager.dndEnabled ? "Do Not Disturb is on" : "No notifications"
                    color: Theme.fgVariant
                }

                ListView {
                    visible: count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: contentHeight
                    interactive: false
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: win.groupedHistory
                    delegate: HistoryItem { now: win.now }
                }
            }
        }

        // Keep the last page mounted through its exit animation.
        Rectangle {
            id: scrim
            anchors.fill: parent
            radius: panel.radius
            property string page: ""
            property real reveal: win.view ? 1 : 0
            Behavior on reveal { NumberAnimation { duration: Theme.settle; easing.type: Easing.OutCubic } }
            visible: reveal > 0 || win.view !== ""
            color: Qt.rgba(0, 0, 0, 0.52 * reveal)
            Connections {
                target: win
                function onViewChanged() { if (win.view) scrim.page = win.view; }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: win.view = ""
                onWheel: event => event.accepted = true
            }


            Rectangle {
                id: sheet
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                height: Math.min(parent.height - 42, sheetContent.implicitHeight + 60)
                radius: 30
                color: Theme.lifted
                opacity: scrim.reveal
                property real pull: drag.active ? Math.max(0, Math.min(10, drag.activeTranslation.y * 0.3)) : 0
                Behavior on pull {
                    enabled: !drag.active
                    NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic }
                }
                transformOrigin: Item.Bottom
                scale: 0.92 + 0.08 * scrim.reveal
                transform: Translate { y: (1 - scrim.reveal) * 10 + sheet.pull }
                Elevation { corner: sheet.radius; spread: 10 }
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }
                    width: 36
                    height: 4
                    radius: 2
                    color: Theme.outline
                    Item {
                        anchors.centerIn: parent
                        width: 140
                        height: 30
                        HoverHandler { cursorShape: Qt.OpenHandCursor }
                        TapHandler { onTapped: win.view = "" }
                        DragHandler {
                            id: drag
                            target: null
                            xAxis.enabled: false
                            onActiveChanged: if (!active && activeTranslation.y > 32) win.view = ""
                        }
                    }
                }
                Flickable {
                    anchors { fill: parent; margins: 20; topMargin: 32 }
                    clip: true
                    contentWidth: width
                    contentHeight: sheetContent.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Loader {
                        id: sheetContent
                        width: parent.width
                        active: scrim.visible && scrim.page !== ""
                        sourceComponent: scrim.page === "wifi" ? wifiView : scrim.page === "bt" ? btView : audioView
                    }
                }
            }
        }
    }

    Component { id: wifiView; WifiView { device: win.wifiDev; onBack: win.view = "" } }
    Component { id: btView; BluetoothView { onBack: win.view = "" } }
    Component { id: audioView; AudioView { onBack: win.view = "" } }
}
