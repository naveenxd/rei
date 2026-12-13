import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.control
import qs.services

// Everything the update check found: each source with its full list, the health checks, and the
// fix for each. Opened from Home's Updates card (Settings tab 9, not in the sidebar).
Page {
    id: page
    title: ""
    spacing: 12
    Component.onCompleted: Updates.checkIfStale()

    readonly property var r: Updates.results
    // Packages whose update only takes effect after a restart.
    readonly property var restart: /^(linux(-lts|-zen|-hardened)?|linux-firmware.*|systemd|glibc|mesa|nvidia.*|intel-ucode|amd-ucode|hyprland|aquamarine|quickshell.*)$/

    component Pill: Rectangle {
        id: pill
        property string label
        property bool strong: false
        signal clicked()
        implicitWidth: pillText.implicitWidth + 26
        implicitHeight: 30
        radius: 15
        color: strong ? Theme.primary : pillArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        BarText { id: pillText; anchors.centerIn: parent; text: pill.label; font.pixelSize: 11; font.bold: true; color: pill.strong ? Theme.fgOnPrimary : Theme.fg }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // One source: a header with its count and action, then every item.
    component Source: Card {
        id: src
        property string key
        property string name
        property string note
        property string action: ""     // updates.sh run target
        property string actionLabel: ""
        property bool packages: true   // items are "name old -> new"
        readonly property var res: page.r[key]
        readonly property int n: res?.n ?? 0
        property bool expanded: n > 0 && n <= 12
        visible: res !== undefined || (Updates.checking && key !== "rei")
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                BarText { text: src.name; font.bold: true }
                BarText { Layout.fillWidth: true; text: src.note; font.pixelSize: 11; color: Theme.outline; elide: Text.ElideRight }
            }
            BarText {
                text: !src.res ? "\u2026" : src.n < 0 ? "Could not check" : src.n === 0 ? "Up to date" : src.n + (src.packages ? " to update" : " new")
                font.pixelSize: 12
                font.bold: src.n !== 0
                color: src.n < 0 ? Theme.error : src.n > 0 ? Theme.fg : Theme.outline
            }
            Pill { visible: src.n > 0 && src.action !== ""; label: src.actionLabel; strong: true; onClicked: Updates.run(src.action) }
        }
        BarText {
            visible: src.n > 12
            text: src.expanded ? "Hide the list" : "Show all " + src.n
            font.pixelSize: 11
            color: Theme.primary
            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: src.expanded = !src.expanded }
        }
        // name  old → new; restart-needing packages marked.
        GridLayout {
            visible: src.expanded
            Layout.fillWidth: true
            columns: src.packages ? 3 : 1
            columnSpacing: 16
            rowSpacing: 4
            Repeater {
                model: src.expanded ? (src.res?.items ?? []).reduce((all, line) => all.concat((() => { // no flatMap in QML's JS
                    if (!src.packages) return [{ text: line, kind: "plain" }];
                    const m = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/) ?? [line, line, "", ""];
                    return [{ text: m[1], kind: page.restart.test(m[1]) ? "restart" : "name" }, { text: m[2], kind: "old" }, { text: m[3] ? "\u2192 " + m[3] : "", kind: "new" }];
                })()), []) : []
                BarText {
                    required property var modelData
                    Layout.fillWidth: modelData.kind === "name" || modelData.kind === "restart" || modelData.kind === "plain"
                    text: modelData.text + (modelData.kind === "restart" ? "  \u21bb" : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    font.features: { "tnum": 1 }
                    color: modelData.kind === "old" ? Theme.outline : modelData.kind === "restart" ? Theme.tertiary : Theme.fg
                }
            }
        }
    }

    // --- Title row with the way back ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            implicitWidth: 32
            implicitHeight: 32
            radius: 16
            color: backArea.containsMouse ? Theme.surfaceAlt : Theme.surface
            Symbol { anchors.centerIn: parent; icon: "chevron-right"; rotation: 180; font.pixelSize: 18 }
            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.settingsTab = 0 }
        }
        BarText { Layout.fillWidth: true; text: "Updates"; font.pixelSize: 18; font.bold: true }
        Pill { label: Updates.checking ? "Checking\u2026" : "Check now"; enabled: !Updates.checking; onClicked: Updates.check() }
    }

    // --- Summary ---
    Card {
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                BarText { text: Updates.headline; font.pixelSize: 16; font.bold: true }
                BarText {
                    text: Updates.checking ? "Asking the package servers; this takes about half a minute."
                        : Updates.checkedAt ? "Last checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm") + ". The update runs in a terminal, where you confirm it."
                        : "Not checked yet."
                    font.pixelSize: 11
                    color: Theme.fgVariant
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
            Pill { visible: Updates.systemCount > 0; label: "Update everything"; strong: true; onClicked: Updates.run("system") }
        }
        RowLayout {
            Layout.fillWidth: true
            BarText {
                Layout.fillWidth: true
                text: "Check when Settings opens (if the last check is over 6 hours old)"
                font.pixelSize: 11
                color: Theme.fgVariant
            }
            Switch { checked: Prefs.autoUpdates; onToggled: Prefs.autoUpdates = !checked }
        }
    }

    Source { key: "system"; name: "Pacman"; note: "Official Arch packages. Updated with the AUR in one step."; action: "system"; actionLabel: "Update" }
    Source { key: "aur"; name: "AUR"; note: "Community packages, built on your machine."; action: "system"; actionLabel: "Update" }
    Source { key: "flatpak"; name: "Flatpak"; note: "Sandboxed apps."; action: "system"; actionLabel: "Update" }
    Source { key: "rei"; name: "rei"; note: "This desktop: new commits on its branch."; action: "rei"; actionLabel: "Update rei"; packages: false }

    // --- Health ---
    SectionLabel { text: "System health" }
    Card {
        spacing: 12
        Repeater {
            model: [
                { key: "failed", title: "Failed services", ok: "No service has failed", bad: n => n + " failed: " + page.r.failed.items.join(", "), action: "Show why" },
                { key: "pacnew", title: "Config files to merge", ok: "No .pacnew files", bad: n => n + " new default config" + (n > 1 ? "s" : "") + " waiting next to yours", action: "Merge" },
                { key: "orphans", title: "Unused packages", ok: "Nothing left over", bad: n => n + " package" + (n > 1 ? "s" : "") + " nothing depends on", action: "Remove" },
                { key: "reboot", title: "Restart", ok: "Running the installed kernel", bad: n => "The kernel was updated: restart to use it", action: "" }
            ]
            ColumnLayout {
                id: health
                required property var modelData
                readonly property int n: page.r[modelData.key]?.n ?? 0
                property bool open: false
                Layout.fillWidth: true
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        implicitWidth: 8
                        implicitHeight: 8
                        radius: 4
                        color: health.n > 0 ? (health.modelData.key === "failed" ? Theme.error : Theme.tertiary) : Theme.surfaceAlt
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        BarText { text: health.modelData.title; font.bold: true; font.pixelSize: 12 }
                        BarText {
                            Layout.fillWidth: true
                            text: !Updates.checkedAt ? "\u2026" : health.n > 0 ? health.modelData.bad(health.n) : health.modelData.ok
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            color: Theme.fgVariant
                        }
                    }
                    BarText {
                        visible: health.n > 0 && ["pacnew", "orphans"].includes(health.modelData.key)
                        text: health.open ? "Hide" : "List"
                        font.pixelSize: 11
                        color: Theme.primary
                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: health.open = !health.open }
                    }
                    Pill { visible: health.n > 0 && health.modelData.action !== ""; label: health.modelData.action; implicitHeight: 26; onClicked: Updates.run(health.modelData.key) }
                }
                Repeater {
                    model: health.open ? page.r[health.modelData.key]?.items ?? [] : []
                    BarText {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 18
                        text: modelData
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
