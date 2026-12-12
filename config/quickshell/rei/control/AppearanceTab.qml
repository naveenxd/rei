import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar

// Hyprland look controls. Drag applies live (hyprctl eval, throttled);
// release saves the value into look.lua.
ColumnLayout {
    id: tab
    readonly property string file: Quickshell.env("HOME") + "/.config/hypr/look.lua"
    readonly property var options: [
        { key: "gaps_in", section: "general", label: "Inner gaps", max: 30 },
        { key: "gaps_out", section: "general", label: "Outer gaps", max: 60 },
        { key: "border_size", section: "general", label: "Border width", max: 10 },
        { key: "rounding", section: "decoration", label: "Rounding", max: 30 }
    ]
    property var values: ({})
    property var pendingApply: ({})

    function apply(key: string, section: string, v: int) {
        values = Object.assign({}, values, { [key]: v });
        pendingApply = Object.assign({}, pendingApply, { [key]: { section: section, v: v } });
        if (!applyTimer.running) applyTimer.start();
    }
    function save(key: string) {
        // look.lua is ours; values are integers we produced, so the sed pattern is safe.
        Quickshell.execDetached(["sed", "-i", "--follow-symlinks", "-E",
            `s/^(\\s*${key} = )[0-9]+/\\1${values[key]}/`, file]);
    }

    spacing: 18

    FileView {
        path: tab.file
        onLoaded: {
            const v = {};
            for (const o of tab.options) {
                const m = text().match(new RegExp(`^\\s*${o.key} = (\\d+)`, "m"));
                if (m) v[o.key] = parseInt(m[1]);
            }
            tab.values = v;
        }
    }

    Timer {
        id: applyTimer
        interval: 50
        onTriggered: {
            const general = [], decoration = [];
            for (const [k, p] of Object.entries(tab.pendingApply))
                (p.section === "general" ? general : decoration).push(`${k} = ${p.v}`);
            tab.pendingApply = {};
            Quickshell.execDetached(["hyprctl", "eval",
                `hl.config({ general = { ${general.join(", ")} }, decoration = { ${decoration.join(", ")} } })`]);
        }
    }

    BarText {
        text: "Appearance"
        font.pixelSize: 16
        font.bold: true
    }

    Repeater {
        model: tab.options
        RowLayout {
            id: opt
            required property var modelData
            Layout.fillWidth: true
            spacing: 16

            BarText {
                text: modelData.label
                Layout.preferredWidth: 140
            }
            Slider {
                Layout.fillWidth: true
                from: 0
                to: opt.modelData.max
                stepSize: 1
                value: tab.values[opt.modelData.key] ?? 0
                onMoved: v => tab.apply(opt.modelData.key, opt.modelData.section, Math.round(v))
                onReleased: tab.save(opt.modelData.key)
            }
            BarText {
                text: (tab.values[opt.modelData.key] ?? "–") + " px"
                Layout.preferredWidth: 48
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    BarText {
        text: "Saved to ~/.config/hypr/look.lua"
        color: Theme.outline
        font.pixelSize: 11
    }

    Item { Layout.fillHeight: true }
}
