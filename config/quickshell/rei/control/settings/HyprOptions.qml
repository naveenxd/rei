import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.bar
import qs.control
import qs.services

// Sliders / switches bound to `key = value` lines of a file in ~/.config/hypr.
// options: [{ key, label, path?, min, max, step, unit?, scale?, type?: "bool" }]
//   path:  Hyprland section for live apply (omit for non-Hyprland files like hypridle.conf)
//   scale: stored = shown * scale (e.g. 60 to show minutes for a seconds value)
// `then`: shell command run after each save (e.g. restart a daemon).
ColumnLayout {
    id: root
    property string file
    property var options: []
    property string then: ""
    property var values: ({})

    function set(o, v) {
        values = Object.assign({}, values, { [o.key]: v });
        if (o.path) HyprConfig.apply(o.path, o.key, v);
    }
    function save(o) {
        if (then) HyprConfig.saveThen(file, o.key, values[o.key], then);
        else HyprConfig.save(file, o.key, values[o.key]);
    }

    spacing: 14

    FileView {
        path: HyprConfig.dir + root.file
        onLoaded: {
            const v = {};
            for (const o of root.options) {
                const x = HyprConfig.read(text(), o.key);
                if (x !== undefined) v[o.key] = x;
            }
            root.values = v;
        }
    }

    Repeater {
        model: root.options

        RowLayout {
            id: row
            required property var modelData
            readonly property bool isBool: modelData.type === "bool"
            readonly property real scale: modelData.scale ?? 1
            readonly property var stored: root.values[modelData.key]
            Layout.fillWidth: true
            spacing: 16

            BarText {
                text: row.modelData.label
                Layout.preferredWidth: 180
            }
            Slider {
                visible: !row.isBool
                Layout.fillWidth: true
                from: row.modelData.min ?? 0
                to: row.modelData.max ?? 1
                stepSize: row.modelData.step ?? 1
                value: row.stored !== undefined ? row.stored / row.scale : from
                // toFixed(2) strips float noise like 0.8500000001 before it reaches the config.
                onMoved: v => root.set(row.modelData, Number((v * row.scale).toFixed(2)))
                onReleased: root.save(row.modelData)
            }
            Item { visible: row.isBool; Layout.fillWidth: true }
            Switch {
                visible: row.isBool
                checked: row.stored === true
                onToggled: { root.set(row.modelData, !checked); root.save(row.modelData); }
            }
            BarText {
                visible: !row.isBool
                text: row.stored === undefined ? "–" : Number((row.stored / row.scale).toFixed(2)) + (row.modelData.unit ?? "")
                Layout.preferredWidth: 64
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
