import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.control
import qs.services

// Everything the update check found: one card of sources (each opens to its full list), one of
// health checks with their fixes, and the auto-check switch. Opened from Home's Updates card
// (Settings tab 9, not in the sidebar).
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
        implicitWidth: pillText.implicitWidth + 24
        implicitHeight: 28
        radius: 14
        color: strong ? Theme.primary : pillArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        BarText { id: pillText; anchors.centerIn: parent; text: pill.label; font.pixelSize: 11; font.bold: true; color: pill.strong ? Theme.fgOnPrimary : Theme.fg }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // One source: a row (name, note, count, chevron) that opens to "name  old → new" lines.
    component Source: ColumnLayout {
        id: src
        property string key
        property string name
        property string note
        property bool packages: true // items are "name old -> new"; rei's are commit subjects
        property bool last: false
        readonly property var res: page.r[key]
        readonly property int n: res?.n ?? 0
        property bool open: false
        visible: res !== undefined || (Updates.checking && key !== "rei")
        Layout.fillWidth: true
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 54
            radius: Theme.rSmall
            color: rowArea.containsMouse && src.n > 0 ? Theme.surface : "transparent"
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    BarText { text: src.name; font.bold: true }
                    BarText { Layout.fillWidth: true; text: src.note; font.pixelSize: 11; color: Theme.outline; elide: Text.ElideRight }
                }
                BarText {
                    text: !src.res ? "Checking…" : src.n < 0 ? "Could not check" : src.n === 0 ? "Up to date" : src.n + (src.packages ? " updates" : " new commits")
                    font.pixelSize: 12
                    font.bold: src.n > 0
                    color: src.n < 0 ? Theme.error : src.n > 0 ? Theme.fg : Theme.outline
                }
                Symbol {
                    icon: "chevron-right"
                    rotation: src.open ? 90 : 0
                    opacity: src.n > 0 ? 1 : 0
                    color: Theme.fgVariant
                    Behavior on rotation { NumberAnimation { duration: Theme.anim } }
                }
            }
            MouseArea {
                id: rowArea
                anchors.fill: parent
                enabled: src.n > 0
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: src.open = !src.open
            }
        }
        // The list: old versions dim, restart-needing packages marked ↻.
        GridLayout {
            visible: src.open
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.topMargin: 2
            Layout.bottomMargin: 10
            columns: src.packages ? 3 : 1
            columnSpacing: 16
            rowSpacing: 4
            Repeater {
                model: src.open ? (src.res?.items ?? []).reduce((all, line) => all.concat((() => { // no flatMap in QML's JS
                    if (!src.packages) return [{ text: line, kind: "plain" }];
                    const m = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/) ?? [line, line, "", ""];
                    return [{ text: m[1], kind: page.restart.test(m[1]) ? "restart" : "name" }, { text: m[2], kind: "old" }, { text: m[3] ? "→ " + m[3] : "", kind: "new" }];
                })()), []) : []
                BarText {
                    required property var modelData
                    Layout.fillWidth: modelData.kind === "name" || modelData.kind === "restart" || modelData.kind === "plain"
                    text: modelData.text + (modelData.kind === "restart" ? "  ↻" : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: modelData.kind === "old" ? Theme.outline : modelData.kind === "restart" ? Theme.tertiary : Theme.fg
                }
            }
        }
        Rectangle { visible: !src.last && (src.key !== "flatpak" || page.r.rei !== undefined); Layout.fillWidth: true; Layout.leftMargin: 12; Layout.rightMargin: 12; implicitHeight: 1; color: Theme.outlineVariant }
    }

    // --- Title row ---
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
        Pill { visible: !Updates.checking; label: "Check now"; onClicked: Updates.check() }
    }

    // --- Summary ---
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                implicitWidth: 44
                implicitHeight: 44
                radius: 22
                color: Updates.total > 0 ? Theme.primaryContainer : Theme.surface
                Symbol {
                    anchors.centerIn: parent
                    icon: "refresh"
                    font.pixelSize: 22
                    color: Updates.total > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                    RotationAnimation on rotation { running: Updates.checking; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                BarText { text: Updates.headline; font.pixelSize: 16; font.bold: true }
                BarText {
                    Layout.fillWidth: true
                    text: Updates.checking ? "Asking the package servers; this takes about half a minute."
                        : Updates.checkedAt ? "Checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm") + (Updates.systemCount > 0 ? ". The update runs in a terminal, where you confirm it." : ".")
                        : "Not checked yet."
                    font.pixelSize: 11
                    color: Theme.fgVariant
                    elide: Text.ElideRight
                }
            }
            Pill { visible: Updates.systemCount > 0; label: "Update system"; strong: true; onClicked: Updates.run("system") }
            Pill { visible: Updates.reiCount > 0; label: "Update rei"; strong: Updates.systemCount === 0; onClicked: Updates.run("rei") }
        }
    }

    // --- Sources ---
    Card {
        spacing: 0
        Source { key: "system"; name: "Pacman"; note: "Official Arch packages" }
        Source { key: "aur"; name: "AUR"; note: "Community packages, built on this machine" }
        Source { key: "flatpak"; name: "Flatpak"; note: "Sandboxed apps" }
        Source { key: "rei"; name: "rei"; note: "This desktop"; packages: false; last: true }
    }

    // --- Health ---
    BarText { Layout.topMargin: 6; text: "System health"; font.bold: true; font.pixelSize: 13 }
    Card {
        spacing: 0
        Repeater {
            model: [
                { key: "failed", title: "Services", ok: "None failed", bad: n => n + " failed: " + page.r.failed.items.join(", "), action: "Show why" },
                { key: "pacnew", title: "Config files", ok: "Nothing to merge", bad: n => n + " new default" + (n > 1 ? "s" : "") + " to merge (.pacnew)", action: "Merge" },
                { key: "orphans", title: "Unused packages", ok: "Nothing left over", bad: n => n + " package" + (n > 1 ? "s" : "") + " nothing depends on", action: "Remove" },
                { key: "reboot", title: "Kernel", ok: "Running the installed one", bad: n => "Updated: restart to use it", action: "" }
            ]
            ColumnLayout {
                id: health
                required property var modelData
                required property int index
                readonly property int n: page.r[modelData.key]?.n ?? 0
                property bool open: false
                Layout.fillWidth: true
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 12
                    Rectangle {
                        implicitWidth: 8
                        implicitHeight: 8
                        radius: 4
                        color: health.n > 0 ? (health.modelData.key === "failed" ? Theme.error : Theme.tertiary) : Theme.surfaceAlt
                    }
                    BarText { Layout.preferredWidth: 130; text: health.modelData.title; font.pixelSize: 12; font.bold: true }
                    BarText {
                        Layout.fillWidth: true
                        text: !Updates.checkedAt ? (Updates.checking ? "Checking…" : "Not checked") : health.n > 0 ? health.modelData.bad(health.n) : health.modelData.ok
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        color: health.n > 0 ? Theme.fg : Theme.fgVariant
                    }
                    BarText {
                        visible: health.n > 0 && ["pacnew", "orphans"].includes(health.modelData.key)
                        text: health.open ? "Hide" : "List"
                        font.pixelSize: 11
                        color: Theme.primary
                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: health.open = !health.open }
                    }
                    Pill { visible: health.n > 0 && health.modelData.action !== ""; label: health.modelData.action; implicitHeight: 24; onClicked: Updates.run(health.modelData.key) }
                }
                Repeater {
                    model: health.open ? page.r[health.modelData.key]?.items ?? [] : []
                    BarText {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 32
                        Layout.rightMargin: 12
                        Layout.bottomMargin: 4
                        text: modelData
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        font.pixelSize: 11
                        color: Theme.fgVariant
                    }
                }
                Rectangle { visible: health.index < 3; Layout.fillWidth: true; Layout.leftMargin: 12; Layout.rightMargin: 12; implicitHeight: 1; color: Theme.outlineVariant }
            }
        }
    }

    // --- Settings ---
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                BarText { text: "Check automatically"; font.pixelSize: 12; font.bold: true }
                BarText { text: "When Settings opens and the last check is over 6 hours old. Uses the network."; font.pixelSize: 11; color: Theme.fgVariant }
            }
            Switch { checked: Prefs.autoUpdates; onToggled: Prefs.autoUpdates = !checked }
        }
    }
}
