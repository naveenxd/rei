import QtQuick
import Quickshell.Services.UPower
import qs

Pill {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage
    readonly property bool charging: dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged

    visible: dev.isLaptopBattery
    color: !charging && pct <= 15 ? "#f38ba8" : Theme.surface

    BarText {
        font.pixelSize: 15
        // md-battery_charging, md-battery_10..90, md-battery
        text: String.fromCodePoint(root.charging ? 0xf0084 : root.pct >= 95 ? 0xf0079 : 0xf007a + Math.max(0, Math.floor(root.pct / 10) - 1))
    }
    BarText { text: Math.round(root.pct) + "%" }
}
