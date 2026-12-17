import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control
import qs.services

// Features: every part that can be switched off, in one place. Window effects are Hyprland options
// (applied live, saved in ~/.config/rei/settings.lua); the rest are Prefs.
Page {
    id: page
    title: "Features"

    property var saved: ""   // settings.lua
    property string look: "" // look.lua, the defaults
    property var live: ({})  // switched while open
    function hyprValue(path, key) {
        const full = path + "." + key;
        if (live[full] !== undefined) return live[full];
        return HyprConfig.read(saved, '\\["' + full + '"\\]');
    }
    readonly property bool animations: hyprValue("animations", "enabled") !== false
    // Blur only shows through transparency, so the two are one choice: "opaque" | "clear" | "blurred".
    readonly property string windows: hyprValue("decoration", "active_opacity") === 1 && hyprValue("decoration", "inactive_opacity") === 1
        ? "opaque" : hyprValue("decoration.blur", "enabled") !== false ? "blurred" : "clear"

    // Applies now and saves. `entries`: [path, key, live value, saved value ("-" = back to default)].
    // One shell for all of them: parallel writers would drop each other's line.
    function setHypr(entries) {
        const next = Object.assign({}, live), args = [];
        for (const [path, key, value, keep] of entries) {
            HyprConfig.apply(path, key, value);
            next[path + "." + key] = value; // `saved` is from page open: this wins over it
            args.push(path + "." + key, String(keep));
        }
        live = next;
        Quickshell.execDetached(["sh", "-c", 's="$1"; shift; while [ $# -gt 1 ]; do "$s" settings.lua "$1" "$2"; shift 2; done',
            "sh", Quickshell.shellDir + "/scripts/user-set.sh", ...args]);
    }
    function setWindows(mode) {
        const see = mode !== "opaque", blur = mode === "blurred";
        const opacity = ["active_opacity", "inactive_opacity"].map(k =>
            ["decoration", k, see ? HyprConfig.read(look, k) ?? 1 : 1, see ? "-" : 1]);
        setHypr([...opacity, ["decoration.blur", "enabled", blur, blur ? "-" : false]]);
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/rei/settings.lua"
        printErrors: false
        onLoaded: page.saved = text()
    }
    FileView {
        path: HyprConfig.dir + "look.lua"
        printErrors: false
        onLoaded: page.look = text()
    }

    component Toggle: RowLayout {
        id: toggle
        property string label
        property string note
        property bool on
        signal flipped(bool value)
        Layout.fillWidth: true
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            BarText { Layout.fillWidth: true; text: toggle.label }
            BarText {
                Layout.fillWidth: true
                visible: toggle.note !== ""
                text: toggle.note
                font.pixelSize: 11
                color: Theme.outline
                wrapMode: Text.Wrap
            }
        }
        Switch { checked: toggle.on; onToggled: toggle.flipped(!toggle.on) }
    }

    component PrefToggle: Toggle {
        property string pref
        on: Prefs[pref]
        onFlipped: v => Prefs[pref] = v
    }

    SectionLabel { text: "Window effects" }
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                BarText { Layout.fillWidth: true; text: "Window background" }
                BarText {
                    text: page.windows === "opaque" ? "Solid windows." : page.windows === "clear" ? "See-through, no blur." : "See-through, blurred behind."
                    font.pixelSize: 11
                    color: Theme.outline
                }
            }
            Segmented {
                Layout.preferredWidth: 280
                Layout.fillWidth: false
                current: page.windows
                options: [{ value: "opaque", label: "Opaque" }, { value: "clear", label: "Clear" }, { value: "blurred", label: "Blurred" }]
                onSelected: v => page.setWindows(v)
            }
        }
        Toggle {
            label: "Animations"
            note: "Window, workspace and panel motion."
            on: page.animations
            onFlipped: v => page.setHypr([["animations", "enabled", v, v ? "-" : false]])
        }
    }

    SectionLabel { text: "Bar" }
    Card {
        PrefToggle { label: "Distro logo"; pref: "barLogo" }
        PrefToggle { label: "Workspaces"; pref: "barWorkspaces" }
        RowLayout {
            visible: Prefs.barWorkspaces
            Layout.fillWidth: true
            Layout.leftMargin: 16
            spacing: 8
            BarText { text: "Workspaces per group"; color: Theme.fgVariant; Layout.fillWidth: true }
            Repeater {
                model: [4, 5, 6, 8, 10]
                Rectangle {
                    id: wsChip
                    required property int modelData
                    readonly property bool on: Prefs.workspaceCount === modelData
                    implicitWidth: wsChipText.implicitWidth + 24
                    implicitHeight: 28
                    radius: Theme.rSmall
                    color: on ? Theme.primaryContainer : Theme.surface
                    border.width: on ? 1 : 0
                    border.color: Theme.primary
                    BarText {
                        id: wsChipText
                        anchors.centerIn: parent
                        text: wsChip.modelData
                        color: wsChip.on ? Theme.fgOnPrimaryContainer : Theme.fg
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Prefs.workspaceCount = wsChip.modelData }
                }
            }
        }
        PrefToggle { label: "System tray"; pref: "barTray" }
        PrefToggle { label: "Now playing"; pref: "barMedia" }
        PrefToggle { label: "Date next to the clock"; pref: "clockDate" }
        PrefToggle { label: "Resources monitor"; note: "The popup on hover always shows everything."; pref: "barResources" }
        RowLayout {
            visible: Prefs.barResources
            Layout.fillWidth: true
            Layout.leftMargin: 16
            spacing: 8
            BarText { text: "Show in the bar"; color: Theme.fgVariant; Layout.fillWidth: true }
            Repeater {
                model: [{ key: "barCpu", label: "CPU" }, { key: "barRam", label: "RAM" }, { key: "barSwap", label: "Swap" }, { key: "barDisk", label: "Disk" }]
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool on: Prefs[modelData.key]
                    implicitWidth: chipText.implicitWidth + 26
                    implicitHeight: 28
                    radius: Theme.rSmall
                    color: on ? Theme.primaryContainer : Theme.surface
                    border.width: on ? 1 : 0
                    border.color: Theme.primary
                    BarText {
                        id: chipText
                        anchors.centerIn: parent
                        text: chip.modelData.label
                        color: chip.on ? Theme.fgOnPrimaryContainer : Theme.fg
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Prefs[chip.modelData.key] = !chip.on }
                }
            }
        }
        PrefToggle {
            visible: Prefs.barResources
            Layout.leftMargin: 16
            label: "Live graphs"
            note: "The last two minutes, instead of meters (about 5 MB more)."
            pref: "resourceGraphs"
        }
    }

    SectionLabel { text: "Control panel" }
    Card {
        PrefToggle { label: "Compact toggles"; note: "Use a 3x2 icon-only grid for quick settings."; pref: "compactToggles" }
    }

    SectionLabel { text: "Background" }
    Card {
        PrefToggle { label: "Screen time"; note: "Track time per app for Screen Time."; pref: "screenTime" }
        PrefToggle { label: "Check updates on Home"; note: "When the last check is over 6 hours old. Uses the network."; pref: "autoUpdates" }
        PrefToggle { label: "Notification sounds"; pref: "notificationSounds" }
    }
}
