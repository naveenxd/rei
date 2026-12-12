import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.services

// CPU, memory, swap and disk in use (each optional in Settings); hover opens a small system monitor
// with all of them, temperature and uptime. Live graphs of the last two minutes are optional
// (Prefs.resourceGraphs).
Pill {
    id: pill
    padding: 10
    rowSpacing: 8
    color: hovered ? Theme.surface : Theme.layer1

    function gib(kib) { return (kib / 1048576).toFixed(1); }
    function hot(v) { return v > 0.9; }

    // Bar items (Settings › Appearance › Bar); the popup always shows everything.
    readonly property var items: [
        Prefs.barCpu ? "cpu" : "", Prefs.barRam ? "ram" : "", Prefs.barSwap && Resources.swapTotal > 0 ? "swap" : "", Prefs.barDisk ? "disk" : ""
    ].filter(Boolean)
    visible: Prefs.barResources && items.length > 0

    // Disk use for the bar, every minute while shown there.
    property real disk: 0
    Timer {
        running: pill.visible && Prefs.barDisk
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: diskProc.running = true
    }
    Process {
        id: diskProc
        command: ["df", "-k", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [used, size] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                pill.disk = size ? used / size : 0;
            }
        }
    }

    Repeater {
        model: pill.items
        RowLayout {
            id: item
            required property string modelData
            required property int index
            readonly property real value: ({ cpu: Resources.cpu, ram: Resources.mem, swap: Resources.swap, disk: pill.disk })[modelData] || 0 // NaN before the first sample
            readonly property color tint: pill.hot(value) ? Theme.error
                : ({ cpu: Theme.primary, ram: Theme.tertiary, swap: Theme.secondary, disk: Theme.secondary })[modelData]
            spacing: 8
            Rectangle { visible: item.index > 0; implicitWidth: 1; implicitHeight: 14; color: Theme.outlineVariant }
            BarText {
                visible: !(item.modelData === "cpu" && Prefs.resourceGraphs)
                // md-speedometer, md-memory, md-swap_horizontal, md-harddisk
                text: String.fromCodePoint(({ cpu: 0xf04c5, ram: 0xf035b, swap: 0xf04e1, disk: 0xf02ca })[item.modelData])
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
                font.bold: item.modelData === "cpu"
                Layout.preferredWidth: item.modelData === "ram" ? -1 : 30
                color: pill.hot(item.value) ? Theme.error : Theme.fg
            }
        }
    }

    BarPopup {
        owner: pill
        content: ColumnLayout {
            id: mon
            spacing: 14
            width: 300
            property real disk: 0
            property string diskDetail: ""
            property string uptime: ""

            // Read once per open.
            Process {
                running: true
                command: ["df", "-k", "--output=used,size", "/"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const [used, size] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                        mon.disk = size ? used / size : 0;
                        mon.diskDetail = pill.gib(used) + " / " + pill.gib(size) + " GB";
                    }
                }
            }
            FileView {
                path: "/proc/uptime"
                onLoaded: {
                    const s = Math.floor(Number(text().split(" ")[0])), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
                    mon.uptime = "up " + (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
                }
            }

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
                    BarText { text: sec.label; font.bold: true }
                    BarText { text: sec.note; color: Theme.fgVariant; font.pixelSize: 11; Layout.fillWidth: true }
                    BarText { text: sec.value; font.bold: true; font.pixelSize: 16; color: sec.tint }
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
                spacing: 5
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                RowLayout {
                    Layout.fillWidth: true
                    BarText { text: m.label; font.bold: true; font.pixelSize: 12; Layout.fillWidth: true }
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
                Layout.fillWidth: true
                BarText { text: "System"; font.bold: true; color: Theme.primary; Layout.fillWidth: true }
                BarText { text: mon.uptime; font.pixelSize: 11; color: Theme.fgVariant }
            }
            RowLayout {
                visible: !Prefs.resourceGraphs
                Layout.fillWidth: true
                spacing: 16
                Meter {
                    label: "CPU"
                    value: Resources.cpu
                    detail: isNaN(Resources.temp) ? "" : Math.round(Resources.temp) + " °C"
                }
                Meter {
                    label: "Memory"
                    value: Resources.mem
                    detail: pill.gib(Resources.memUsed) + " / " + pill.gib(Resources.memTotal) + " GB"
                }
            }
            Section {
                visible: Prefs.resourceGraphs
                label: "CPU"
                note: isNaN(Resources.temp) ? "" : "  " + Math.round(Resources.temp) + " °C"
                value: Math.round(Resources.cpu * 100) + "%"
                tint: pill.hot(Resources.cpu) ? Theme.error : Theme.primary
                history: Resources.cpuHistory
            }
            Section {
                visible: Prefs.resourceGraphs
                label: "Memory"
                note: "  " + pill.gib(Resources.memUsed) + " / " + pill.gib(Resources.memTotal) + " GB"
                value: Math.round(Resources.mem * 100) + "%"
                tint: pill.hot(Resources.mem) ? Theme.error : Theme.tertiary
                history: Resources.memHistory
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                Meter {
                    visible: Resources.swapTotal > 0
                    label: "Swap"
                    value: Resources.swap
                    detail: pill.gib(Resources.swapUsed) + " / " + pill.gib(Resources.swapTotal) + " GB"
                }
                Meter { label: "Disk"; value: mon.disk; detail: mon.diskDetail }
            }
        }
    }
}
