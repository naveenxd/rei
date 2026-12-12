import QtQuick
import Quickshell.Services.UPower

// Active power profile (power-profiles-daemon over D-Bus, no polling). Click cycles.
Pill {
    readonly property var order: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
    interactive: true
    onClicked: {
        const next = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length];
        PowerProfiles.profile = next === PowerProfile.Performance && !PowerProfiles.hasPerformanceProfile ? PowerProfile.PowerSaver : next;
    }

    BarText {
        font.pixelSize: 15
        // md-leaf / md-scale_balance / md-speedometer
        text: String.fromCodePoint(PowerProfiles.profile === PowerProfile.PowerSaver ? 0xf032a
            : PowerProfiles.profile === PowerProfile.Performance ? 0xf04c5 : 0xf05d1)
    }
}
