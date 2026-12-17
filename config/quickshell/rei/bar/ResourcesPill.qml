import QtQuick
import QtQuick.Layouts
import qs
import qs.services

// CPU, memory, swap and disk in use (each optional in Settings); hover opens a small system monitor
// with all of them and the CPU temperature. Live graphs of the last two minutes are optional
// (Prefs.resourceGraphs).
Pill {
    id: pill
    padding: 12
    rowSpacing: 0 // items space themselves around their dividers
    color: hovered ? Theme.surface : Theme.layer1

    function gib(kib) { return (kib / 1048576).toFixed(1); }
    function hot(v) { return v > 0.9; }
    readonly property var icons: ({ cpu: "cpu", ram: "memory", swap: "arrows-exchange", disk: "database" })

    // Bar items (Settings › Features); the popup always shows everything.
    readonly property var items: [
        Prefs.barCpu ? "cpu" : "", Prefs.barRam ? "ram" : "", Prefs.barSwap && Resources.swapTotal > 0 ? "swap" : "", Prefs.barDisk ? "disk" : ""
    ].filter(Boolean)
    visible: Prefs.barResources && items.length > 0

    Repeater {
        model: pill.items
        RowLayout {
            id: item
            required property string modelData
            required property int index
            readonly property real value: ({ cpu: Resources.cpu, ram: Resources.mem, swap: Resources.swap, disk: Resources.disk })[modelData] || 0 // NaN before the first sample
            readonly property color tint: pill.hot(value) ? Theme.error
                : ({ cpu: Theme.tertiary, ram: Theme.primary, swap: Theme.secondary, disk: Theme.secondary })[modelData]
            spacing: 6
            Rectangle {
                visible: item.index > 0
                implicitWidth: 1
                implicitHeight: 14
                color: Theme.outlineVariant
                Layout.leftMargin: 6
                Layout.rightMargin: 6
            }
            Symbol {
                visible: !(item.modelData === "cpu" && Prefs.resourceGraphs)
                icon: pill.icons[item.modelData]
                font.pixelSize: 14
                color: item.tint
            }
            Loader {
                active: item.modelData === "cpu" && Prefs.resourceGraphs // the canvas costs memory: only when enabled
                visible: active
                sourceComponent: Graph {
                    implicitWidth: 44
                    implicitHeight: 18
                    values: Resources.cpuHistory
                    color: item.tint
                    lineWidth: 1.2
                    showBaseline: false
                }
            }
            BarText {
                text: item.modelData === "ram" ? pill.gib(Resources.memUsed) + "G" : Math.round(item.value * 100) + "%"
                font.family: Theme.mono
                font.weight: (item.modelData === "cpu") ? Font.DemiBold : Font.Normal
                color: pill.hot(item.value) ? Theme.error : Theme.fg
            }
        }
    }

    BarPopup {
        owner: pill
        onOpenChanged: if (open) Resources.refreshDisk(false)
        content: ColumnLayout {
            id: mon
            spacing: 14
            width: 300

            component Section: ColumnLayout {
                id: sec
                property string label
                property string value
                property string note
                property color tint
                property var history
                spacing: 6
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    BarText { text: sec.label; font.weight: Font.DemiBold }
                    BarText { text: sec.note; color: Theme.fgVariant; font.pixelSize: 11; Layout.fillWidth: true }
                    BarText { text: sec.value; font.weight: Font.DemiBold; font.pixelSize: 16; color: sec.tint }
                }
                Graph {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    values: sec.history
                    color: sec.tint
                }
            }

            component Meter: ColumnLayout {
                id: m
                property string label
                property string detail
                property real value
                property string iconName
                spacing: 5
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Symbol { icon: m.iconName; font.pixelSize: 13; color: Theme.fgVariant }
                    BarText { text: m.label; font.weight: Font.DemiBold; font.pixelSize: 12; Layout.fillWidth: true }
                    BarText { text: Math.round(m.value * 100) + "%"; font.pixelSize: 12; color: pill.hot(m.value) ? Theme.error : Theme.fg }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Theme.surfaceAlt
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, m.value))
                        height: parent.height
                        radius: 2
                        color: pill.hot(m.value) ? Theme.error : Theme.secondary
                    }
                }
                BarText { text: m.detail; font.pixelSize: 10; color: Theme.fgVariant }
            }

            RowLayout {
                visible: !Prefs.resourceGraphs
                Layout.fillWidth: true
                spacing: 16
                Meter {
                    label: "CPU"
                    iconName: pill.icons.cpu
                    value: Resources.cpu
                    detail: isNaN(Resources.temp) ? "" : Math.round(Resources.temp) + " °C"
                }
                Meter {
                    label: "Memory"
                    iconName: pill.icons.ram
                    value: Resources.mem
                    detail: pill.gib(Resources.memUsed) + " / " + pill.gib(Resources.memTotal) + " GB"
                }
            }
            Loader {
                active: Prefs.resourceGraphs
                visible: active
                Layout.fillWidth: true
                sourceComponent: Section {
                    label: "CPU"
                    note: isNaN(Resources.temp) ? "" : "  " + Math.round(Resources.temp) + " °C"
                    value: Math.round(Resources.cpu * 100) + "%"
                    tint: pill.hot(Resources.cpu) ? Theme.error : Theme.primary
                    history: Resources.cpuHistory
                }
            }
            Loader {
                active: Prefs.resourceGraphs
                visible: active
                Layout.fillWidth: true
                sourceComponent: Section {
                    label: "Memory"
                    note: "  " + pill.gib(Resources.memUsed) + " / " + pill.gib(Resources.memTotal) + " GB"
                    value: Math.round(Resources.mem * 100) + "%"
                    tint: pill.hot(Resources.mem) ? Theme.error : Theme.tertiary
                    history: Resources.memHistory
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                Meter {
                    visible: Resources.swapTotal > 0
                    label: "Swap"
                    iconName: pill.icons.swap
                    value: Resources.swap
                    detail: pill.gib(Resources.swapUsed) + " / " + pill.gib(Resources.swapTotal) + " GB"
                }
                Meter { label: "Disk"; iconName: pill.icons.disk; value: Resources.disk; detail: Resources.diskDetail }
            }
        }
    }
}
