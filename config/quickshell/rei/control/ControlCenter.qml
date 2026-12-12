import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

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
    property string profile: ""
    property string vpn: "none" // "<backend> on|off" from scripts/vpn.sh
    readonly property bool vpnOn: vpn.endsWith(" on")

    property string view: "" // "", "wifi", "bt": detail views replace the main page

    function run(cmd) {
        Quickshell.execDetached(cmd);
        ShellState.closeControlCenter();
    }

    Process {
        running: true
        command: ["pgrep", "-u", Quickshell.env("USER"), "-x", "hyprsunset"]
        onExited: code => win.nightLight = code === 0
    }
    Process {
        running: true
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector { onStreamFinished: win.profile = text.trim() }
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
        property int glyph
        signal clicked()
        implicitWidth: 36
        implicitHeight: 36
        radius: 18
        color: hbArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        BarText { anchors.centerIn: parent; text: String.fromCodePoint(hb.glyph); font.pixelSize: 16 }
        MouseArea {
            id: hbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hb.clicked()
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
        Keys.onEscapePressed: win.view ? win.view = "" : ShellState.closeControlCenter()

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            // --- Header: user@host and session buttons ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    BarText {
                        text: Quickshell.env("USER")
                        font.pixelSize: 15
                        font.bold: true
                    }
                    BarText {
                        text: hostFile.text().trim()
                        font.pixelSize: 10
                        color: Theme.fgVariant
                    }
                }
                HeaderButton { glyph: 0xf0493; onClicked: ShellState.openSettings() }               // md-cog
                HeaderButton { glyph: 0xf033e; onClicked: win.run(["loginctl", "lock-session"]) }   // md-lock
                HeaderButton {                                                                      // md-power
                    glyph: 0xf0425
                    onClicked: win.run(["sh", "-c", "pkill -u \"$USER\" wlogout || wlogout -C \"$HOME/.cache/rei/wlogout.css\" -p layer-shell -b 5 -T 380 -B 380"])
                }
            }

            Loader {
                Layout.fillWidth: true
                active: win.view === "wifi"
                visible: active
                sourceComponent: WifiView { device: win.wifiDev; onBack: win.view = "" }
            }
            Loader {
                Layout.fillWidth: true
                active: win.view === "bt"
                visible: active
                sourceComponent: BluetoothView { onBack: win.view = "" }
            }

            ColumnLayout {
                visible: win.view === ""
                Layout.fillWidth: true
                spacing: 12

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                Tile {
                    glyph: Networking.wifiEnabled ? 0xf05a9 : 0xf05aa
                    label: "Wi-Fi"
                    sub: win.wifiNet?.name ?? (Networking.wifiEnabled ? "Not connected" : "Off")
                    active: Networking.wifiEnabled
                    more: true
                    onMoreClicked: win.view = "wifi"
                    onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", Networking.wifiEnabled ? "off" : "on"])
                }
                Tile {
                    readonly property var connected: win.bt?.devices.values.find(d => d.connected) ?? null
                    glyph: win.bt?.enabled ? 0xf00af : 0xf00b2
                    label: "Bluetooth"
                    sub: !win.bt ? "No adapter" : !win.bt.enabled ? "Off" : connected ? (connected.name || "Connected") : "On"
                    active: win.bt?.enabled ?? false
                    more: true
                    onMoreClicked: win.view = "bt"
                    onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
                }
                Tile {
                    glyph: 0xf0582 // md-vpn
                    label: "VPN"
                    sub: win.vpn === "none" ? "Not installed" : win.vpn.split(" ")[0]
                    active: win.vpnOn
                    onClicked: {
                        if (win.vpn === "none" || vpnProc.running) return;
                        vpnProc.command = [Quickshell.shellDir + "/scripts/vpn.sh", "toggle"];
                        vpnProc.running = true;
                    }
                }
                Tile {
                    glyph: 0xf0176 // md-coffee
                    label: "Stay awake"
                    sub: Caffeine.active ? "No idle or sleep" : "Off"
                    active: Caffeine.active
                    onClicked: Caffeine.active = !Caffeine.active
                }
                Tile {
                    glyph: 0xf0594
                    label: "Night Light"
                    sub: win.nightLight ? "4500K" : "Off"
                    active: win.nightLight
                    onClicked: {
                        if (win.nightLight) Quickshell.execDetached(["pkill", "-u", Quickshell.env("USER"), "-x", "hyprsunset"]);
                        else Quickshell.execDetached(["hyprsunset", "-t", "4500"]);
                        win.nightLight = !win.nightLight;
                    }
                }
                Tile {
                    glyph: NotificationManager.dndEnabled ? 0xf009b : 0xf009a
                    label: "Do Not Disturb"
                    sub: NotificationManager.dndEnabled ? "On" : "Off"
                    active: NotificationManager.dndEnabled
                    onClicked: NotificationManager.dndEnabled = !NotificationManager.dndEnabled
                }
            }

            Segmented {
                Layout.fillWidth: true
                visible: win.profile !== ""
                current: win.profile
                options: [
                    { value: "power-saver", label: "Saver", glyph: 0xf032a },      // md-leaf
                    { value: "balanced", label: "Balanced", glyph: 0xf05d1 },      // md-scale_balance
                    { value: "performance", label: "Performance", glyph: 0xf04c5 } // md-speedometer
                ]
                onSelected: v => {
                    Quickshell.execDetached(["powerprofilesctl", "set", v]);
                    win.profile = v;
                }
            }

            // --- Sliders ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                BarText {
                    readonly property real v: win.sink?.audio?.volume ?? 0
                    text: String.fromCodePoint(win.sink?.audio?.muted ? 0xf0581 : v < 0.34 ? 0xf057f : v < 0.67 ? 0xf0580 : 0xf057e)
                    font.pixelSize: 18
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
                BarText {
                    text: String.fromCodePoint(0xf00e0)
                    font.pixelSize: 18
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

            MediaCard {}

            // --- Notification history ---
            RowLayout {
                Layout.fillWidth: true
                BarText {
                    Layout.fillWidth: true
                    text: "Notifications"
                    font.bold: true
                }
                BarText {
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
            }

            BarText {
                visible: NotificationManager.history.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                horizontalAlignment: Text.AlignHCenter
                text: "No notifications"
                color: Theme.outline
            }

            ListView {
                visible: count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 320)
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: NotificationManager.history
                delegate: HistoryItem {}
            }
            }
        }
    }
}
