import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.bar

// Inline Bluetooth devices. The adapter discovers only while this view exists.
ColumnLayout {
    id: view
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name || d.deviceName)
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || (a.name || "").localeCompare(b.name || ""))
    signal back()

    spacing: 8
    Component.onCompleted: if (adapter?.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false

    DetailHeader {
        title: "Bluetooth"
        checked: view.adapter?.enabled ?? false
        busy: view.adapter?.discovering ?? false
        onBack: view.back()
        onToggled: if (view.adapter) {
            view.adapter.enabled = !view.adapter.enabled;
            if (view.adapter.enabled) view.adapter.discovering = true;
        }
    }

    BarText {
        visible: !view.adapter
        text: "No Bluetooth adapter"
        color: Theme.outline
    }

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 340)
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: view.devices

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                || modelData.state === BluetoothDeviceState.Disconnecting
            property bool connectAfterPair: false
            width: ListView.view.width
            height: 44
            radius: Theme.rSmall
            color: modelData.connected ? Theme.primaryContainer : rowArea.containsMouse ? Theme.surfaceAlt : Theme.surface

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 10
                BarText {
                    text: String.fromCodePoint(row.modelData.icon.includes("audio") || row.modelData.icon.includes("head") ? 0xf02cb // md-headphones
                        : row.modelData.icon.includes("phone") ? 0xf011c // md-cellphone
                        : row.modelData.icon.includes("input") ? 0xf030c : 0xf00af) // md-keyboard / md-bluetooth
                    font.pixelSize: 16
                    color: row.modelData.connected ? Theme.fgOnPrimaryContainer : Theme.fg
                }
                BarText {
                    Layout.fillWidth: true
                    text: row.modelData.name || row.modelData.deviceName
                    elide: Text.ElideRight
                    font.bold: row.modelData.connected
                    color: row.modelData.connected ? Theme.fgOnPrimaryContainer : Theme.fg
                }
                BarText {
                    text: row.busy ? "…" : row.modelData.connected
                        ? (row.modelData.batteryAvailable ? Math.round(row.modelData.battery * 100) + "%" : "Connected")
                        : row.modelData.paired ? "Paired" : "Pair"
                    font.pixelSize: 11
                    color: row.modelData.connected ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                }
            }
            MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const d = row.modelData;
                    if (row.busy) return;
                    if (d.connected) d.disconnect();
                    else if (d.paired) d.connect();
                    else { d.trusted = true; row.connectAfterPair = true; d.pair(); }
                }
            }
            Connections {
                target: row.modelData
                function onPairedChanged() {
                    if (row.modelData.paired && row.connectAfterPair) { row.connectAfterPair = false; row.modelData.connect(); }
                }
            }
        }
    }
}
