import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs

// Battery; hover shows state and time left.
Pill {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage
    readonly property bool charging: dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged
    readonly property bool low: !charging && pct <= 15

    function duration(s) {
        if (!s) return "";
        const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60);
        return (h ? h + " h " : "") + m + " min";
    }

    visible: dev.isLaptopBattery
    color: low ? Theme.error : "transparent"

    BarText {
        font.pixelSize: 15
        color: root.low ? Theme.barBg : Theme.fg
        // md-battery_charging, md-battery_10..90, md-battery
        text: String.fromCodePoint(root.charging ? 0xf0084 : root.pct >= 95 ? 0xf0079 : 0xf007a + Math.max(0, Math.floor(root.pct / 10) - 1))
    }
    BarText { text: Math.round(root.pct) + "%"; color: root.low ? Theme.barBg : Theme.fg }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 4
            BarText { text: "Battery " + Math.round(root.pct) + "%"; font.bold: true }
            BarText {
                text: root.dev.state === UPowerDeviceState.FullyCharged ? "Fully charged"
                    : root.charging ? "Charging" + (root.dev.timeToFull ? ", full in " + root.duration(root.dev.timeToFull) : "")
                    : root.dev.timeToEmpty ? root.duration(root.dev.timeToEmpty) + " left" : "Discharging"
                color: Theme.fgVariant
                font.pixelSize: 11
            }
        }
    }
}
