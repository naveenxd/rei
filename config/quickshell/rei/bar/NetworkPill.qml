import QtQuick
import Quickshell.Networking

Pill {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wired: devices.some(d => d.type !== DeviceType.Wifi && d.connected)

    BarText {
        font.pixelSize: 15
        // md-wifi_strength_1..4, md-ethernet, md-wifi_strength_off_outline
        text: {
            if (root.network) return String.fromCodePoint([0xf091f, 0xf0922, 0xf0925, 0xf0928][Math.min(3, Math.floor(root.network.signalStrength * 4))]);
            if (root.wired) return String.fromCodePoint(0xf0200);
            return String.fromCodePoint(0xf092e);
        }
    }
}
