import QtQuick
import QtQuick.Layouts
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

    component Device: Rectangle {
        id: dev
        required property var modelData
        property bool current
        signal picked()
        Layout.fillWidth: true
        implicitHeight: 34
        radius: Theme.rNormal
        color: current ? Theme.primaryContainer : area.containsMouse ? Theme.surface : "transparent"
        BarText {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            font.bold: dev.current
            color: dev.current ? Theme.fgOnPrimaryContainer : Theme.fg
            text: (dev.current ? String.fromCodePoint(0xf012c) + "  " : "     ") + (dev.modelData.nickname || dev.modelData.description || dev.modelData.name)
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

    SectionLabel { text: "Output" }
    Card {
        Volume { node: page.sink }
        Repeater {
            model: page.devices.filter(n => n.isSink)
            Device {
                current: modelData === page.sink
                onPicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }

    SectionLabel { text: "Input" }
    Card {
        Volume { node: page.source }
        Repeater {
            model: page.devices.filter(n => !n.isSink)
            Device {
                current: modelData === page.source
                onPicked: Pipewire.preferredDefaultAudioSource = modelData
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
