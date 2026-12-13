import QtQuick
import QtQuick.Layouts
import Quickshell.Io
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
    // md-pulse, md-memory (chip), md-swap_horizontal, fa-hdd (as in end-4's resources)
    readonly property var glyphs: ({ cpu: 0xf0430, ram: 0xf035b, swap: 0xf04e1, disk: 0xf0a0 })

    // Bar items (Settings › Features); the popup always shows everything.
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
            BarText {
                visible: !(item.modelData === "cpu" && Prefs.resourceGraphs)
                text: String.fromCodePoint(pill.glyphs[item.modelData])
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
                text: item.modelData === "ram" ? pill.gib(Resources.memUsed).padStart(4) + "G" : String(Math.round(item.value * 100)).padStart(3) + "%"
                font.bold: item.modelData === "cpu"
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
                property int glyph
                spacing: 5
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    BarText { text: String.fromCodePoint(m.glyph); font.pixelSize: 13; color: Theme.fgVariant }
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
                visible: !Prefs.resourceGraphs
                Layout.fillWidth: true
                spacing: 16
                Meter {
                    label: "CPU"
                    glyph: pill.glyphs.cpu
                    value: Resources.cpu
                    detail: isNaN(Resources.temp) ? "" : Math.round(Resources.temp) + " °C"
                }
                Meter {
                    label: "Memory"
                    glyph: pill.glyphs.ram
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
                    glyph: pill.glyphs.swap
                    value: Resources.swap
                    detail: pill.gib(Resources.swapUsed) + " / " + pill.gib(Resources.swapTotal) + " GB"
                }
                Meter { label: "Disk"; glyph: pill.glyphs.disk; value: mon.disk; detail: mon.diskDetail }
            }
        }
    }
}
