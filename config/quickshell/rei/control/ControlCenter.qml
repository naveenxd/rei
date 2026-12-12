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
    margins { top: 6; right: 8 }
    exclusiveZone: 0
    implicitWidth: 380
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
    readonly property var profiles: ["power-saver", "balanced", "performance"]

    Process {
        running: true
        command: ["pgrep", "-x", "hyprsunset"]
        onExited: code => win.nightLight = code === 0
    }
    Process {
        running: true
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector { onStreamFinished: win.profile = text.trim() }
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }

    Rectangle {
        id: panel
        width: parent.width
        implicitHeight: content.implicitHeight + 28
        radius: 22
        color: Theme.glass
        border.width: 1
        border.color: Theme.surfaceAlt
        focus: true
        Keys.onEscapePressed: ShellState.closeControlCenter()

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: 8
                columnSpacing: 8

                Tile {
                    glyph: Networking.wifiEnabled ? 0xf05a9 : 0xf05aa
                    label: "Wi-Fi"
                    sub: win.wifiNet?.name ?? (Networking.wifiEnabled ? "On" : "Off")
                    active: Networking.wifiEnabled
                    onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", Networking.wifiEnabled ? "off" : "on"])
                }
                Tile {
                    glyph: win.bt?.enabled ? 0xf00af : 0xf00b2
                    label: "Bluetooth"
                    sub: win.bt ? (win.bt.enabled ? "On" : "Off") : "No adapter"
                    active: win.bt?.enabled ?? false
                    onClicked: Quickshell.execDetached(["bluetoothctl", "power", win.bt?.enabled ? "off" : "on"])
                }
                Tile {
                    glyph: 0xf0594
                    label: "Night Light"
                    sub: win.nightLight ? "4500K" : "Off"
                    active: win.nightLight
                    onClicked: {
                        if (win.nightLight) Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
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
                Tile {
                    // md-leaf / md-scale_balance / md-speedometer
                    glyph: win.profile === "power-saver" ? 0xf032a : win.profile === "performance" ? 0xf04c5 : 0xf05d1
                    label: "Power"
                    sub: win.profile || "Unavailable"
                    active: win.profile === "performance"
                    onClicked: {
                        if (!win.profile) return;
                        const next = win.profiles[(win.profiles.indexOf(win.profile) + 1) % win.profiles.length];
                        Quickshell.execDetached(["powerprofilesctl", "set", next]);
                        win.profile = next;
                    }
                }
                Tile {
                    glyph: 0xf0493 // md-cog
                    label: "Settings"
                    onClicked: ShellState.openSettings()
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
