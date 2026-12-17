import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs
import qs.bar
import qs.control
import qs.services

// Sound & Power: output/input device and volume, brightness, idle timeouts (hypridle.conf).
Page {
    id: page
    title: "Sound & Power"
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [page.sink, page.source] }

    // Device chip: devices sit side by side and wrap.
    component Device: Rectangle {
        id: dev
        required property var modelData
        property bool current
        signal picked()
        implicitWidth: Math.min(devText.implicitWidth + 28, 260)
        implicitHeight: 34
        radius: Theme.rSmall
        color: current ? Theme.primaryContainer : area.containsMouse ? Theme.surfaceAlt : Theme.surface
        border.width: current ? 1 : 0
        border.color: Theme.primary
        BarText {
            id: devText
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            font.weight: (dev.current) ? Font.DemiBold : Font.Normal
            color: dev.current ? Theme.fgOnPrimaryContainer : Theme.fg
            text: dev.modelData.nickname || dev.modelData.description || dev.modelData.name
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: dev.picked()
        }
    }

    component Volume: RowLayout {
        id: vol
        property PwNode node
        Layout.fillWidth: true
        spacing: 12
        BarText {
            text: String.fromCodePoint(vol.node?.audio?.muted ? 0xf0581 : 0xf057e)
            font.pixelSize: 18
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (vol.node?.audio) vol.node.audio.muted = !vol.node.audio.muted
            }
        }
        Slider {
            Layout.fillWidth: true
            to: 1.5
            value: vol.node?.audio?.volume ?? 0
            onMoved: v => { if (vol.node?.audio) vol.node.audio.volume = v; }
        }
        BarText {
            text: Math.round((vol.node?.audio?.volume ?? 0) * 100) + "%"
            Layout.preferredWidth: 44
            horizontalAlignment: Text.AlignRight
        }
    }

    // Output and input side by side.
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: [
                { label: "Output", sinks: true },
                { label: "Input", sinks: false }
            ]
            ColumnLayout {
                id: side
                required property var modelData
                readonly property PwNode node: modelData.sinks ? page.sink : page.source
                Layout.fillWidth: true
                Layout.preferredWidth: 1 // equal columns
                Layout.alignment: Qt.AlignTop
                spacing: 8
                SectionLabel { text: side.modelData.label }
                Card {
                    Layout.fillWidth: true
                    Volume { node: side.node }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: page.devices.filter(n => n.isSink === side.modelData.sinks)
                            Device {
                                current: modelData === side.node
                                onPicked: {
                                    if (side.modelData.sinks) Pipewire.preferredDefaultAudioSink = modelData;
                                    else Pipewire.preferredDefaultAudioSource = modelData;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    SectionLabel { text: "Notifications" }
    Card {
        RowLayout {
            Layout.fillWidth: true
            BarText { text: "Play a sound for new notifications"; Layout.fillWidth: true }
            Switch { checked: Prefs.notificationSounds; onToggled: Prefs.notificationSounds = !checked }
        }
        RowLayout {
            visible: Prefs.notificationSounds
            Layout.fillWidth: true
            spacing: 10
            BarText { text: "Chime"; Layout.fillWidth: true }
            Segmented {
                implicitWidth: 260
                options: [
                    { value: "chime",  label: "Chime" },
                    { value: "pop",    label: "Pop" },
                    { value: "bell",   label: "Bell" },
                    { value: "subtle", label: "Subtle" }
                ]
                current: Prefs.notificationSound
                onSelected: v => {
                    Prefs.notificationSound = v;
                    Quickshell.execDetached(["pw-play", Quickshell.shellDir + "/assets/sounds/" + v + ".oga"]);
                }
            }
            Rectangle {
                implicitWidth: testLabel.implicitWidth + 24
                implicitHeight: 34
                radius: Theme.rSmall
                color: testArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                BarText {
                    id: testLabel
                    anchors.centerIn: parent
                    text: "Test"
                    font.pixelSize: 12
                    color: Theme.fg
                }
                MouseArea {
                    id: testArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["pw-play", Quickshell.shellDir + "/assets/sounds/" + Prefs.notificationSound + ".oga"])
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            BarText { text: "Record system audio during screen recordings"; Layout.fillWidth: true }
            Switch { checked: Prefs.recordAudio; onToggled: Prefs.recordAudio = !checked }
        }
        BarText {
            text: "Silent while Do Not Disturb is on, and for apps that ask for silence."
            font.pixelSize: 11
            color: Theme.outline
        }
    }

    SectionLabel { text: "Brightness"; visible: Brightness.device !== "" }
    Card {
        visible: Brightness.device !== "";
        RowLayout {
            visible: Brightness.device !== ""
            Layout.fillWidth: true
            spacing: 12
            BarText { text: String.fromCodePoint(0xf00e0); font.pixelSize: 18 }
            Slider {
                Layout.fillWidth: true
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
            BarText {
                text: Math.round(Brightness.value * 100) + "%"
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    SectionLabel { text: "Idle (hypridle)" }
    Card {
        HyprOptions {
            Layout.fillWidth: true
            file: "hypridle.conf"
            then: "pkill -u \"$USER\" -x hypridle; setsid -f hypridle >/dev/null 2>&1"
            options: [
                { key: "$lock_timeout", label: "Lock after", min: 1, max: 60, scale: 60, unit: " min" },
                { key: "$dpms_timeout", label: "Screen off after", min: 1, max: 60, scale: 60, unit: " min" },
                { key: "$suspend_timeout", label: "Suspend after", min: 5, max: 180, step: 5, scale: 60, unit: " min" }
            ]
        }
    }
}
