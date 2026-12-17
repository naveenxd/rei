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

    Symbol {
        font.pixelSize: 15
        color: root.low ? Theme.barBg : Theme.fg
        icon: root.charging ? "battery-charging"
            : root.pct >= 80 ? "battery-4"
            : root.pct >= 55 ? "battery-3"
            : root.pct >= 30 ? "battery-2"
            : root.pct >= 10 ? "battery-1"
            : "battery"
    }
    BarText { text: Math.round(root.pct) + "%"; color: root.low ? Theme.barBg : Theme.fg }

    BarPopup {
        owner: root
        content: ColumnLayout {
            spacing: 4
            BarText { text: "Battery " + Math.round(root.pct) + "%"; font.weight: Font.DemiBold }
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
