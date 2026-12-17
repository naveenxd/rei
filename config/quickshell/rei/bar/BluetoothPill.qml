import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs

// Connected Bluetooth device indicator; hover shows device name and battery.
Pill {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: adapter?.enabled ? (adapter.devices.values.find(d => d.connected) ?? null) : null

    visible: connected !== null

    Symbol {
        font.pixelSize: 15
        icon: "bluetooth"
    }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 4
            BarText {
                text: root.connected?.name || root.connected?.deviceName || "Bluetooth"
                font.weight: Font.DemiBold
            }
            BarText {
                text: root.connected?.batteryAvailable
                    ? "Battery " + Math.round(root.connected.battery * 100) + "%"
                    : "Connected"
                color: Theme.fgVariant
                font.pixelSize: 11
            }
        }
    }
}
