import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs

// Network state; hover shows the connection.
Pill {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var wiredDev: devices.find(d => d.type !== DeviceType.Wifi && d.connected) ?? null

    Symbol {
        font.pixelSize: 15
        icon: {
            if (root.network) return ["wifi-1", "wifi-2", "wifi"][Math.min(2, Math.floor(root.network.signalStrength * 3))];
            if (root.wiredDev) return "plug";
            return "wifi-off";
        }
    }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 4
            BarText {
                text: root.network ? root.network.name : root.wiredDev ? "Wired" : Networking.wifiEnabled ? "Not connected" : "Wi-Fi off"
                font.weight: Font.DemiBold
            }
            BarText {
                visible: root.network !== null
                text: "Signal " + Math.round((root.network?.signalStrength ?? 0) * 100) + "%  ·  " + (root.wifi?.name ?? "")
                color: Theme.fgVariant
                font.pixelSize: 11
            }
            BarText {
                visible: root.wiredDev !== null
                text: root.wiredDev?.name ?? ""
                color: Theme.fgVariant
                font.pixelSize: 11
            }
        }
    }
}
