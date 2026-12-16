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
    property string icon: ""  // Tabler name (IconFont.qml)
    property bool muted: false
    property real value: 0
    // 0..1 eased in and out; the window exists while it is above 0.
    property real progress: shown ? 1 : 0
    Behavior on progress { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    // Ignore the burst of change signals while the sink binds at startup.
    property bool armed: false

    function show(icon: string, value: real, muted: bool) {
        // Sliders in the Control Center already show the value.
        if (!armed || ShellState.controlCenterOpen) return;
        root.icon = icon;
        root.muted = muted;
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
        show(a.muted ? "volume-off" : a.volume < 0.01 ? "volume-3" : a.volume < 0.5 ? "volume-2" : "volume",
            a.volume, a.muted);
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }

    // --- Brightness ---
    Connections {
        target: Brightness
        function onUpdated() { root.show("sun", Math.max(0.01, Brightness.value), false); }
    }

    // --- Window ---
    LazyLoader {
        active: root.progress > 0

        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            // Top-center, placed just below the bar (respects its exclusive zone).
            anchors.top: true
            margins.top: 8
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "rei-osd"
            implicitWidth: 220
            implicitHeight: 44
            color: "transparent"
            mask: Region {} // click-through

            // Minimal pill: icon, thin bar, percent.
            Rectangle {
                width: 220
                height: 36
                y: (root.progress - 1) * 10 // slides down as it appears
                opacity: root.progress
                radius: height / 2
                color: Theme.bg
                border.width: 1
                border.color: Theme.outlineVariant

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10
                    Symbol {
                        icon: root.icon
                        font.pixelSize: 16
                        color: root.muted ? Theme.outline : Theme.primary
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: Theme.surfaceAlt
                        Rectangle {
                            width: parent.width * root.value
                            height: parent.height
                            radius: 2
                            color: root.muted ? Theme.outline : Theme.primary
                            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }
                    }
                    BarText {
                        text: Math.round(root.value * 100)
                        font.pixelSize: 11
                        color: Theme.fgVariant
                        Layout.preferredWidth: 22
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
