import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.services

// Displays & Input: monitors (hyprctl monitors -j) with their scale, and input options (hyprland.lua).
Page {
    id: page
    title: "Displays & Input"
    property var monitors: []
    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
    property var layouts: ({}) // xkb layout codes, to refuse a typo before it reaches Hyprland

    // Applies now and saves in ~/.config/rei/settings.lua (["monitor.NAME.{scale,mode,position}"]).
    function applyMonitor(m, patch) {
        const mode = patch.mode ?? `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`;
        const position = patch.position ?? `${m.x}x${m.y}`;
        const scale = patch.scale ?? m.scale;
        Quickshell.execDetached(["hyprctl", "eval",
            `hl.monitor({ output = "${m.name}", mode = "${mode}", position = "${position}", scale = ${scale} })`]);
        for (const [k, v] of Object.entries(patch)) HyprConfig.saveUser("monitor." + m.name, "", k, v, "");
        refresh.start();
    }
    function setScale(m, s) { applyMonitor(m, { scale: s }); }
    function modesFor(m) {
        const seen = new Set(), out = [];
        for (const raw of (m.availableModes ?? [])) {
            const clean = raw.replace(/Hz$/i, "");
            if (!seen.has(clean)) { seen.add(clean); out.push(clean); }
            if (out.length >= 8) break;
        }
        return out;
    }
    function positionsFor(m) {
        const out = [{ label: "Auto", value: "auto" }, { label: "Origin (0×0)", value: "0x0" }];
        for (const o of page.monitors) {
            if (o.name === m.name) continue;
            const rightX = Math.round(o.x + o.width / o.scale);
            out.push({ label: "Right of " + o.name, value: `${rightX}x${o.y}` });
        }
        return out;
    }
    Timer { id: refresh; interval: 400; onTriggered: monitorsProc.running = true }

    FileView {
        path: "/usr/share/X11/xkb/rules/evdev.lst"
        printErrors: false
        onLoaded: {
            const section = text().split("! layout")[1]?.split("\n!")[0] ?? "";
            const set = {};
            for (const line of section.split("\n")) { // no String.matchAll in QML's JS
                const m = line.match(/^\s+(\S+)\s/);
                if (m) set[m[1]] = true;
            }
            page.layouts = set;
        }
    }

    Process {
        id: monitorsProc
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector { onStreamFinished: page.monitors = JSON.parse(text || "[]") }
    }

    SectionLabel { text: "Displays" }
    Repeater {
        model: page.monitors
        Rectangle {
            id: mon
            required property var modelData
            readonly property string currentMode: `${modelData.width}x${modelData.height}@${modelData.refreshRate.toFixed(2)}`
            readonly property string currentPos: `${modelData.x}x${modelData.y}`
            Layout.fillWidth: true
            implicitHeight: monCol.implicitHeight + 28
            radius: Theme.rNormal
            color: Theme.layer1
            ColumnLayout {
                id: monCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; leftMargin: 16; rightMargin: 16 }
                spacing: 6
                BarText {
                    text: String.fromCodePoint(0xf0379) + "  " + mon.modelData.name + (mon.modelData.focused ? "  (focused)" : "")
                    font.weight: Font.DemiBold
                }
                BarText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Theme.outline
                    font.pixelSize: 11
                    text: `${mon.modelData.width}×${mon.modelData.height} @ ${mon.modelData.refreshRate.toFixed(0)} Hz · pos ${mon.currentPos} · ${mon.modelData.description}`
                }
                RowLayout {
                    Layout.topMargin: 4
                    spacing: 6
                    BarText { text: "Scale"; Layout.preferredWidth: 64; color: Theme.fgVariant; font.pixelSize: 11 }
                    Repeater {
                        model: page.scales
                        Rectangle {
                            id: chip
                            required property real modelData
                            readonly property bool on: Math.abs(mon.modelData.scale - modelData) < 0.01
                            implicitWidth: 52
                            implicitHeight: 26
                            radius: 13
                            color: on ? Theme.primary : chipArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                            BarText { anchors.centerIn: parent; text: chip.modelData + "×"; font.pixelSize: 11; font.weight: (chip.on) ? Font.DemiBold : Font.Normal; color: chip.on ? Theme.fgOnPrimary : Theme.fg }
                            MouseArea {
                                id: chipArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (!chip.on) page.setScale(mon.modelData, chip.modelData)
                            }
                        }
                    }
                }
                RowLayout {
                    visible: (mon.modelData.availableModes ?? []).length > 0
                    Layout.fillWidth: true
                    spacing: 6
                    BarText { text: "Mode"; Layout.preferredWidth: 64; Layout.alignment: Qt.AlignTop; Layout.topMargin: 5; color: Theme.fgVariant; font.pixelSize: 11 }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: page.modesFor(mon.modelData)
                            Rectangle {
                                id: modeChip
                                required property string modelData
                                readonly property bool on: mon.currentMode === modelData
                                implicitWidth: modeText.implicitWidth + 20
                                implicitHeight: 26
                                radius: 13
                                color: on ? Theme.primary : modeArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                                BarText { id: modeText; anchors.centerIn: parent; text: modeChip.modelData.replace("@", " @ ") + " Hz"; font.pixelSize: 11; font.weight: (modeChip.on) ? Font.DemiBold : Font.Normal; color: modeChip.on ? Theme.fgOnPrimary : Theme.fg }
                                MouseArea {
                                    id: modeArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (!modeChip.on) page.applyMonitor(mon.modelData, { mode: modeChip.modelData })
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    visible: page.monitors.length > 1
                    Layout.fillWidth: true
                    spacing: 6
                    BarText { text: "Position"; Layout.preferredWidth: 64; Layout.alignment: Qt.AlignTop; Layout.topMargin: 5; color: Theme.fgVariant; font.pixelSize: 11 }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: page.positionsFor(mon.modelData)
                            Rectangle {
                                id: posChip
                                required property var modelData
                                readonly property bool on: mon.currentPos === modelData.value
                                implicitWidth: posText.implicitWidth + 20
                                implicitHeight: 26
                                radius: 13
                                color: on ? Theme.primary : posArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                                BarText { id: posText; anchors.centerIn: parent; text: posChip.modelData.label; font.pixelSize: 11; font.weight: (posChip.on) ? Font.DemiBold : Font.Normal; color: posChip.on ? Theme.fgOnPrimary : Theme.fg }
                                MouseArea {
                                    id: posArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.applyMonitor(mon.modelData, { position: posChip.modelData.value })
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    SectionLabel { text: "Touchpad & Keyboard" }
    Card {
        HyprOptions {
            Layout.fillWidth: true
            file: "hyprland.lua"
            options: [
                { key: "natural_scroll", path: "input.touchpad", label: "Natural scroll", type: "bool" },
                { key: "scroll_factor", path: "input.touchpad", label: "Scroll speed", min: 0.1, max: 2, step: 0.1 },
                { key: "repeat_rate", path: "input", label: "Key repeat rate", min: 10, max: 80, unit: "/s" },
                { key: "repeat_delay", path: "input", label: "Key repeat delay", min: 150, max: 800, step: 25, unit: " ms" },
                // "us" or a list ("us,de"; switch with the layout keys). Enter applies.
                { key: "kb_layout", path: "input", label: "Keyboard layout", type: "text",
                  valid: v => /^[a-z_]+(,[a-z_]+)*$/.test(v) && v.split(",").every(l => page.layouts[l] || !Object.keys(page.layouts).length) }
            ]
        }
    }
}
