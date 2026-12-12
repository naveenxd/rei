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

    BarText {
        font.pixelSize: 15
        // md-wifi_strength_1..4, md-ethernet, md-wifi_strength_off_outline
        text: {
            if (root.network) return String.fromCodePoint([0xf091f, 0xf0922, 0xf0925, 0xf0928][Math.min(3, Math.floor(root.network.signalStrength * 4))]);
            if (root.wiredDev) return String.fromCodePoint(0xf0200);
            return String.fromCodePoint(0xf092e);
        }
    }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 4
            BarText {
                text: root.network ? root.network.name : root.wiredDev ? "Wired" : Networking.wifiEnabled ? "Not connected" : "Wi-Fi off"
                font.bold: true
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
