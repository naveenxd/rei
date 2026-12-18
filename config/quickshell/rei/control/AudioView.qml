import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs
import qs.bar

// Inline audio output switcher & per-app stream mixer.
ColumnLayout {
    id: view
    readonly property PwNode defaultSink: Pipewire.defaultAudioSink
    readonly property PwNode defaultSource: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isSink && n.isStream && n.audio)
    signal back()

    PwObjectTracker { objects: [view.defaultSource, ...view.sinks, ...view.streams] }

    spacing: 8

    DetailHeader {
        title: "Audio"
        checked: !(view.defaultSink?.audio?.muted ?? false)
        onBack: view.back()
        onToggled: if (view.defaultSink?.audio) view.defaultSink.audio.muted = !view.defaultSink.audio.muted
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.outlineVariant
    }

    BarText {
        text: "OUTPUT DEVICE"
        font.pixelSize: 10
        font.letterSpacing: 1.5
        font.weight: Font.DemiBold
        color: Theme.fgVariant
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: view.sinks
            Rectangle {
                id: sinkRow
                required property PwNode modelData
                readonly property bool current: modelData === view.defaultSink
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Theme.rSmall
                color: current ? Theme.primary : sinkArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                border.width: current ? 0 : 1
                border.color: Theme.outlineVariant
                Behavior on color { ColorAnimation { duration: Theme.anim } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 10
                    Symbol {
                        icon: sinkRow.current ? "volume" : "volume-2"
                        font.pixelSize: 16
                        color: sinkRow.current ? Theme.fgOnPrimary : Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: sinkRow.modelData.nickname || sinkRow.modelData.description || sinkRow.modelData.name
                        elide: Text.ElideRight
                        font.weight: (sinkRow.current) ? Font.DemiBold : Font.Normal
                        color: sinkRow.current ? Theme.fgOnPrimary : Theme.fg
                    }
                    BarText {
                        visible: sinkRow.current
                        text: "Active"
                        font.pixelSize: 10
                        opacity: 0.85
                        color: Theme.fgOnPrimary
                    }
                }
                MouseArea {
                    id: sinkArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Pipewire.preferredDefaultAudioSink = sinkRow.modelData
                }
            }
        }
    }

    BarText {
        Layout.topMargin: 4
        text: "APP MIXER"
        font.pixelSize: 10
        font.letterSpacing: 1.5
        font.weight: Font.DemiBold
        color: Theme.fgVariant
    }

    BarText {
        visible: view.streams.length === 0
        text: "No active audio streams"
        font.pixelSize: 12
        color: Theme.outline
    }

    ListView {
        visible: view.streams.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 190)
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: view.streams

        delegate: Rectangle {
            id: streamRow
            required property PwNode modelData
            readonly property bool muted: modelData.audio?.muted ?? false
            readonly property real vol: modelData.audio?.volume ?? 0
            width: ListView.view.width
            height: 54
            radius: Theme.rSmall
            color: Theme.surface
            border.width: 1
            border.color: Theme.outlineVariant

            ColumnLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 7; bottomMargin: 7 }
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    BarText {
                        Layout.fillWidth: true
                        text: streamRow.modelData.properties["application.name"]
                            || streamRow.modelData.description
                            || streamRow.modelData.name
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    BarText {
                        text: streamRow.muted ? "Muted" : Math.round(streamRow.vol * 100) + "%"
                        font.pixelSize: 11
                        color: streamRow.muted ? Theme.error : Theme.fgVariant
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Symbol {
                        icon: streamRow.muted ? "volume-off" : streamRow.vol < 0.5 ? "volume-2" : "volume"
                        font.pixelSize: 16
                        color: streamRow.muted ? Theme.error : Theme.fgVariant
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (streamRow.modelData.audio) streamRow.modelData.audio.muted = !streamRow.muted
                        }
                    }
                    Slider {
                        Layout.fillWidth: true
                        value: streamRow.vol
                        onMoved: v => { if (streamRow.modelData.audio) streamRow.modelData.audio.volume = v; }
                    }
                }
            }
        }
    }

    BarText {
        visible: view.defaultSource !== null
        Layout.topMargin: 4
        text: "MICROPHONE"
        font.pixelSize: 10
        font.letterSpacing: 1.5
        font.weight: Font.DemiBold
        color: Theme.fgVariant
    }

    Rectangle {
        id: micCard
        visible: view.defaultSource !== null
        readonly property bool micMuted: view.defaultSource?.audio?.muted ?? false
        readonly property real micVol: view.defaultSource?.audio?.volume ?? 0
        Layout.fillWidth: true
        implicitHeight: 54
        radius: Theme.rSmall
        color: Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 7; bottomMargin: 7 }
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                BarText {
                    Layout.fillWidth: true
                    text: view.defaultSource?.nickname || view.defaultSource?.description || view.defaultSource?.name || "Microphone"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                BarText {
                    text: micCard.micMuted ? "Muted" : Math.round(micCard.micVol * 100) + "%"
                    font.pixelSize: 11
                    color: micCard.micMuted ? Theme.error : Theme.fgVariant
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Symbol {
                    icon: micCard.micMuted ? "microphone-off" : "microphone"
                    font.pixelSize: 16
                    color: micCard.micMuted ? Theme.error : Theme.fgVariant
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (view.defaultSource?.audio) view.defaultSource.audio.muted = !view.defaultSource.audio.muted
                    }
                }
                Slider {
                    Layout.fillWidth: true
                    value: micCard.micVol
                    onMoved: v => { if (view.defaultSource?.audio) view.defaultSource.audio.volume = v; }
                }
            }
        }
    }
}
