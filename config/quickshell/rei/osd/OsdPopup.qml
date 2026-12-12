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
    property string title: ""
    property bool muted: false
    property real value: 0
    // 0..1 eased in and out; the window exists while it is above 0.
    property real progress: shown ? 1 : 0
    Behavior on progress { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    // Ignore the burst of change signals while the sink binds at startup.
    property bool armed: false

    function show(icon: string, title: string, value: real, muted: bool) {
        // Sliders in the Control Center already show the value.
        if (!armed || ShellState.controlCenterOpen) return;
        root.icon = icon;
        root.title = title;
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
            a.muted ? "Muted" : "Volume", a.volume, a.muted);
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }

    // --- Brightness ---
    Connections {
        target: Brightness
        function onUpdated() { root.show("sun", "Brightness", Brightness.value, false); }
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
            implicitWidth: 300
            implicitHeight: 72
            color: "transparent"
            mask: Region {} // click-through

            Rectangle {
                id: card
                width: 300
                height: 64
                y: (root.progress - 1) * 12 // slides down as it appears
                opacity: root.progress
                radius: Theme.rLarge
                color: Theme.bg
                border.width: 1
                border.color: Theme.outlineVariant
                readonly property color accent: root.muted ? Theme.outline : Theme.primary

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 16
                    spacing: 12

                    Rectangle {
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: 20
                        color: root.muted ? Theme.surfaceAlt : Theme.primaryContainer
                        Symbol {
                            anchors.centerIn: parent
                            icon: root.icon
                            fill: true
                            font.pixelSize: 20
                            color: root.muted ? Theme.fgVariant : Theme.fgOnPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        RowLayout {
                            Layout.fillWidth: true
                            BarText { text: root.title; font.bold: true; Layout.fillWidth: true }
                            BarText {
                                text: Math.round(root.value * 100) + "%"
                                color: root.muted ? Theme.outline : Theme.fgVariant
                                font.pixelSize: 12
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: 4
                            color: Theme.surfaceAlt
                            Rectangle {
                                width: Math.max(height, parent.width * root.value)
                                visible: root.value > 0
                                height: parent.height
                                radius: 4
                                color: card.accent
                                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }
            }
        }
    }
}
