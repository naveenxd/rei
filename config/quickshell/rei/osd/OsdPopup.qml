import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs
import qs.bar
import qs.services

// Volume / brightness OSD, just below the bar. Event-driven only (PipeWire signals, inotify on sysfs).
// The window exists only while shown.
Scope {
    id: root

    property bool shown: false
    property string icon: ""
    property real value: 0
    // Ignore the burst of change signals while the sink binds at startup.
    property bool armed: false

    function show(icon: string, value: real) {
        // Sliders in the Control Center already show the value.
        if (!armed || ShellState.controlCenterOpen) return;
        root.icon = icon;
        root.value = Math.max(0, Math.min(1, value));
        shown = true;
        hideTimer.restart();
    }

    Timer { interval: 1500; running: true; onTriggered: root.armed = true }
    Timer { id: hideTimer; interval: 1800; onTriggered: root.shown = false }

    // --- Volume ---
    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }

    function showVolume() {
        const a = sink?.audio;
        if (!a) return;
        // md-volume_off / low / medium / high
        show(String.fromCodePoint(a.muted ? 0xf0581 : a.volume < 0.34 ? 0xf057f : a.volume < 0.67 ? 0xf0580 : 0xf057e), a.muted ? 0 : a.volume);
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }

    // --- Brightness ---
    Connections {
        target: Brightness
        function onUpdated() { root.show(String.fromCodePoint(0xf00e0), Brightness.value); } // md-brightness_6
    }

    // --- Window ---
    LazyLoader {
        active: root.shown

        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            // Top-center, placed just below the bar (respects its exclusive zone).
            anchors.top: true
            margins.top: 8
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "rei-osd"
            implicitWidth: pill.width
            implicitHeight: pill.height
            color: "transparent"
            mask: Region {} // click-through

            Rectangle {
                id: pill
                width: 260
                height: 44
                radius: height / 2
                color: Theme.glass
                border.width: 1
                border.color: Theme.surfaceAlt
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: 120 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 12

                    BarText {
                        text: root.icon
                        font.pixelSize: 18
                        color: Theme.primary
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Theme.surfaceAlt

                        Rectangle {
                            width: parent.width * root.value
                            height: parent.height
                            radius: 3
                            color: Theme.primary
                            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }
                    }

                    BarText {
                        text: Math.round(root.value * 100) + "%"
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
