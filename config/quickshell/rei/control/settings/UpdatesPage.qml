import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.control
import qs.services

// Arch Update Manager: selectable sources (rei, Pacman, AUR, Flatpak), package diff tables,
// live pkexec/update output, system health checks, and non-Arch fallback notes.
Page {
    id: page
    title: ""
    spacing: 12
    Component.onCompleted: { Updates.checkIfStale(); Updates.checkRei(); }

    readonly property var r: Updates.results
    readonly property var restart: /^(linux(-lts|-zen|-hardened|-rt.*|-cachyos.*)?|linux-firmware.*|systemd|glibc|mesa|nvidia.*|intel-ucode|amd-ucode|hyprland|aquamarine|quickshell.*)$/

    function rebootHits(items) {
        if (!items) return 0;
        let c = 0;
        for (const l of items) {
            const name = l.split(/\s+/)[0] ?? "";
            if (page.restart.test(name)) c++;
        }
        return c;
    }
    readonly property int pendingRebootCount: rebootHits(page.r.system?.items) + rebootHits(page.r.aur?.items)

    component Pill: Rectangle {
        id: pill
        property string label
        property bool strong: false
        property bool accent: false
        signal clicked()
        implicitWidth: pillText.implicitWidth + 24
        implicitHeight: 28
        radius: 14
        color: strong ? Theme.primary
            : accent ? Theme.primaryContainer
            : pillArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        border.width: strong || accent ? 0 : 1
        border.color: Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: Theme.anim } }
        BarText {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            font.pixelSize: 11
            font.bold: true
            color: pill.strong ? Theme.fgOnPrimary : pill.accent ? Theme.fgOnPrimaryContainer : Theme.fg
        }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // Selectable source row with expandable package table or commit list.
    component Source: ColumnLayout {
        id: src
        property string key
        property string icon
        property string name
        property string note
        property bool packages: true
        property bool last: false
        readonly property var res: page.r[key]
        readonly property int n: res?.n ?? 0
        readonly property int selCount: packages ? Updates.selectedPkgCount(key) : (Updates.isSelected(key) ? n : 0)
        readonly property bool isRunning: Updates.step === key
        readonly property string stepState: Updates.stepStatus[key] ?? ""
        property bool open: false
        visible: res !== undefined || (Updates.checking && key !== "rei")
        Layout.fillWidth: true
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 56
            radius: Theme.rSmall
            color: rowArea.containsMouse && src.n > 0 ? Theme.surface : "transparent"
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 12

                // Checkbox when updates exist; spinner/status badge during or after run.
                Item {
                    implicitWidth: 20
                    implicitHeight: 20
                    Rectangle {
                        visible: src.stepState === "" && src.n > 0
                        anchors.fill: parent
                        radius: 6
                        color: Updates.isSelected(src.key) ? Theme.primary : "transparent"
                        border.width: Updates.isSelected(src.key) ? 0 : 1.5
                        border.color: Theme.outline
                        opacity: Updates.applying ? 0.5 : 1
                        Symbol { anchors.centerIn: parent; visible: Updates.isSelected(src.key); icon: "check"; font.pixelSize: 14; color: Theme.fgOnPrimary }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            enabled: !Updates.applying
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Updates.toggle(src.key)
                        }
                    }
                    Symbol {
                        visible: src.stepState !== "" || src.n <= 0
                        anchors.centerIn: parent
                        icon: src.stepState === "ok" ? "check"
                            : src.stepState === "failed" ? "x"
                            : src.stepState === "running" ? "refresh"
                            : src.icon
                        font.pixelSize: 18
                        color: src.stepState === "ok" ? Theme.primary
                            : src.stepState === "failed" ? Theme.error
                            : src.n < 0 ? Theme.error : Theme.fgVariant
                        RotationAnimation on rotation { running: src.stepState === "running"; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    BarText { text: src.name; font.pixelSize: 13; font.bold: true }
                    BarText { Layout.fillWidth: true; text: src.note; font.pixelSize: 11; color: Theme.fgVariant; elide: Text.ElideRight }
                }

                Rectangle {
                    implicitWidth: countLbl.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: src.n > 0 ? Theme.primaryContainer : Theme.surface
                    border.width: src.n > 0 ? 0 : 1
                    border.color: Theme.outlineVariant
                    BarText {
                        id: countLbl
                        anchors.centerIn: parent
                        text: src.isRunning ? "Updating…"
                            : !src.res ? "Checking…"
                            : src.n < 0 ? "Check failed"
                            : src.n === 0 ? "Up to date"
                            : (src.packages && src.selCount !== src.n ? src.selCount + "/" : "") + src.n + (src.packages ? " update" + (src.n > 1 ? "s" : "") : " commit" + (src.n > 1 ? "s" : ""))
                        font.pixelSize: 10
                        font.bold: true
                        color: src.n < 0 ? Theme.error : src.n > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                    }
                }

                Symbol {
                    icon: "chevron-right"
                    rotation: src.open ? 90 : 0
                    opacity: src.n > 0 ? 1 : 0.25
                    color: Theme.fgVariant
                    Behavior on rotation { NumberAnimation { duration: Theme.anim } }
                }
            }
            MouseArea {
                id: rowArea
                anchors.fill: parent
                enabled: src.n > 0
                hoverEnabled: true
                cursorShape: src.n > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: src.open = !src.open
            }
        }

        // Expanded package diff table (with per-package checkboxes) or commit list.
        ColumnLayout {
            visible: src.open && src.n > 0
            Layout.fillWidth: true
            Layout.leftMargin: 36
            Layout.rightMargin: 12
            Layout.topMargin: 2
            Layout.bottomMargin: 10
            spacing: 6

            RowLayout {
                visible: src.packages
                Layout.fillWidth: true
                spacing: 10
                BarText { Layout.preferredWidth: 16; text: "" }
                BarText { Layout.fillWidth: true; text: "Package"; font.pixelSize: 10; font.bold: true; color: Theme.outline }
                BarText { Layout.preferredWidth: 110; text: "Installed"; font.pixelSize: 10; font.bold: true; color: Theme.outline; elide: Text.ElideRight }
                BarText { Layout.preferredWidth: 120; text: "Available"; font.pixelSize: 10; font.bold: true; color: Theme.outline; elide: Text.ElideRight }
            }

            Repeater {
                model: src.open && src.packages ? (src.res?.items ?? []) : []
                Rectangle {
                    id: pkgRow
                    required property string modelData
                    readonly property var parts: modelData.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/) ?? [modelData, modelData, "", ""]
                    readonly property string pkg: parts[1]
                    readonly property string oldVer: parts[2]
                    readonly property string newVer: parts[3]
                    readonly property bool needsReboot: page.restart.test(pkg)
                    readonly property bool checked: Updates.isPkgSelected(src.key, pkg)

                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: 6
                    color: pkgHover.hovered ? Theme.surface : "transparent"
                    HoverHandler { id: pkgHover }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                        spacing: 10

                        Rectangle {
                            implicitWidth: 16
                            implicitHeight: 16
                            radius: 4
                            color: pkgRow.checked ? Theme.primary : "transparent"
                            border.width: pkgRow.checked ? 0 : 1.5
                            border.color: Theme.outline
                            opacity: Updates.applying ? 0.5 : 1
                            Symbol {
                                anchors.centerIn: parent
                                visible: pkgRow.checked
                                icon: "check"
                                font.pixelSize: 12
                                color: Theme.fgOnPrimary
                            }
                        }

                        BarText {
                            Layout.fillWidth: true
                            text: pkgRow.pkg + (pkgRow.needsReboot ? "  ↻" : "")
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            font.bold: pkgRow.checked
                            color: !pkgRow.checked ? Theme.outline : pkgRow.needsReboot ? Theme.tertiary : Theme.fg
                        }
                        BarText {
                            Layout.preferredWidth: 110
                            text: pkgRow.oldVer
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            color: Theme.outline
                        }
                        BarText {
                            Layout.preferredWidth: 120
                            text: pkgRow.newVer ? "→ " + pkgRow.newVer : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            color: pkgRow.checked ? Theme.fg : Theme.outline
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !Updates.applying
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Updates.togglePkg(src.key, pkgRow.pkg)
                    }
                }
            }

            Repeater {
                model: src.open && !src.packages ? (src.res?.items ?? []).slice(0, 12) : []
                BarText {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    text: "•  " + modelData
                    textFormat: Text.PlainText
                    font.pixelSize: 11
                    color: Theme.fgVariant
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle { visible: !src.last; Layout.fillWidth: true; Layout.leftMargin: 12; Layout.rightMargin: 12; implicitHeight: 1; color: Theme.outlineVariant }
    }

    // --- Title row with rei status pill & Check now ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: 17
            color: backArea.containsMouse ? Theme.surfaceAlt : Theme.surface
            border.width: 1
            border.color: Theme.outlineVariant
            Symbol { anchors.centerIn: parent; icon: "chevron-right"; rotation: 180; font.pixelSize: 18; color: Theme.fgVariant }
            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.settingsTab = 0 }
        }
        BarText { Layout.fillWidth: true; text: "Updates"; font.pixelSize: 18; font.bold: true }
        Pill {
            visible: page.r.rei !== undefined || Updates.checkingRei
            label: Updates.step === "rei" ? "rei · Updating…"
                : Updates.checkingRei || !page.r.rei ? "rei · Checking…"
                : Updates.reiCount > 0 ? "rei · " + Updates.reiCount + " update" + (Updates.reiCount > 1 ? "s" : "")
                : (page.r.rei?.n ?? 0) < 0 ? "rei · Check failed"
                : "rei · Up to date"
            accent: Updates.reiCount > 0
            onClicked: {
                if (Updates.reiCount > 0 && !Updates.applying) Updates.updateRei();
                else Updates.checkRei();
            }
        }
        Pill { visible: !Updates.checking; label: "Check now"; onClicked: Updates.check() }
    }

    // --- Non-Arch notice ---
    Card {
        visible: Updates.checkedAt !== null && (!Updates.isArch || !Updates.hasCheckupdates)
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Symbol { icon: "alert-circle"; font.pixelSize: 20; color: Theme.tertiary }
            BarText {
                Layout.fillWidth: true
                text: !Updates.isArch
                    ? "Non-Arch distro detected: Pacman, AUR, .pacnew, and orphan checks are Arch-only. rei, Flatpak, and systemd health still work."
                    : "pacman-contrib (checkupdates) is not installed: install it for safe Pacman update checks."
                font.pixelSize: 11
                color: Theme.fgVariant
                wrapMode: Text.Wrap
            }
        }
    }

    // --- Summary & Batch Action Card ---
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                implicitWidth: 44
                implicitHeight: 44
                radius: 22
                color: Updates.total > 0 ? Theme.primary : Theme.surface
                border.width: Updates.total > 0 ? 0 : 1
                border.color: Theme.outlineVariant
                Symbol {
                    anchors.centerIn: parent
                    icon: "refresh"
                    font.pixelSize: 21
                    color: Updates.total > 0 ? Theme.fgOnPrimary : Theme.fgVariant
                    RotationAnimation on rotation { running: Updates.checking || Updates.applying; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                BarText {
                    readonly property var names: ({ system: "Pacman", aur: "AUR", flatpak: "Flatpak", rei: "rei" })
                    text: Updates.applying ? "Updating " + (names[Updates.step] ?? "") + "…" : Updates.headline
                    font.pixelSize: 16
                    font.bold: true
                }
                BarText {
                    Layout.fillWidth: true
                    text: Updates.applying ? "Authentication is requested via polkit when needed. Leaving this page does not stop it."
                        : Updates.checking ? "Querying repositories, AUR, and remotes…"
                        : Updates.checkedAt ? "Checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm")
                            + (page.pendingRebootCount > 0 ? "  ·  " + page.pendingRebootCount + " package(s) require reboot ↻" : "")
                        : "Not checked yet."
                    font.pixelSize: 11
                    color: page.pendingRebootCount > 0 && !Updates.checking && !Updates.applying ? Theme.tertiary : Theme.fgVariant
                    elide: Text.ElideRight
                }
            }
            Pill {
                visible: Updates.total > 0 && !Updates.applying
                label: Updates.chosen.length > 0 ? "Select none" : "Select all"
                onClicked: Updates.selectAll(Updates.chosen.length === 0)
            }
            Pill {
                visible: Updates.total > 0 && !Updates.applying
                label: "In terminal"
                onClicked: Updates.run(Updates.systemCount > 0 ? "system" : "rei")
            }
            Pill {
                visible: Updates.total > 0 || Updates.applying
                label: Updates.applying ? "Updating…" : "Update selected (" + Updates.chosen.length + ")"
                strong: Updates.chosen.length > 0 && !Updates.applying
                opacity: strong || Updates.applying ? 1 : 0.5
                onClicked: Updates.apply()
            }
        }
    }

    // --- Selectable Sources ---
    BarText { Layout.topMargin: 4; text: "Sources"; font.bold: true; font.pixelSize: 13 }
    Card {
        spacing: 0
        Source {
            key: "rei"
            icon: "git-branch"
            name: "rei"
            note: Updates.reiHead ? "Dotfiles & shell  ·  At " + Updates.reiHead : "Dotfiles and Quickshell desktop"
            packages: false
        }
        Source {
            key: "system"
            icon: "download"
            name: "Pacman"
            note: "Official Arch repositories" + (page.rebootHits(page.r.system?.items) > 0 ? "  ·  " + page.rebootHits(page.r.system?.items) + " require reboot ↻" : "")
        }
        Source {
            key: "aur"
            icon: "terminal-2"
            name: "AUR"
            note: (Updates.aurHelper ? Updates.aurHelper + "  ·  " : "") + "Community packages (review PKGBUILDs in terminal)"
        }
        Source {
            key: "flatpak"
            icon: "database"
            name: "Flatpak"
            note: "Sandboxed desktop applications"
            last: true
        }
    }

    // --- Live output of the last update ---
    Card {
        visible: Updates.applying || Updates.log.length > 0
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            BarText { text: "Update log"; font.bold: true; font.pixelSize: 13 }
            BarText {
                Layout.fillWidth: true
                text: Updates.applying ? "Running…" : Updates.applyExit === 0 ? "Finished successfully" : Updates.applyExit === 2 ? "Not started (lock busy)" : Updates.applyExit > 0 ? "Failed — retry in terminal for interactive prompts" : ""
                font.pixelSize: 11
                color: Updates.applyExit > 0 && !Updates.applying ? Theme.error : Theme.fgVariant
                elide: Text.ElideRight
            }
            Pill { visible: Updates.applyExit > 0 && !Updates.applying; label: "In terminal"; implicitHeight: 24; onClicked: Updates.run(Updates.systemCount > 0 ? "system" : "rei") }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 220
            radius: Theme.rSmall
            color: Theme.bg
            border.width: 1
            border.color: Theme.outlineVariant
            ListView {
                id: logView
                anchors.fill: parent
                anchors.margins: 10
                clip: true
                model: Updates.log
                boundsBehavior: Flickable.StopAtBounds
                onCountChanged: positionViewAtEnd()
                delegate: BarText {
                    required property string modelData
                    width: logView.width
                    text: modelData
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: "monospace"
                    font.pixelSize: 11
                    color: /^(error|warning|:: |==> ERROR|\[FAIL\])/i.test(modelData)
                        ? (/^(error|==> ERROR|\[FAIL\])/i.test(modelData) ? Theme.error : Theme.fg)
                        : Theme.fgVariant
                }
            }
        }
    }

    // --- Health ---
    BarText { Layout.topMargin: 4; text: "System health"; font.bold: true; font.pixelSize: 13 }
    Card {
        spacing: 0
        Repeater {
            model: [
                { key: "failed", title: "Services", ok: "None failed", bad: n => n + " failed: " + page.r.failed.items.join(", "), action: "Show why" },
                { key: "pacnew", title: "Config files", ok: "Nothing to merge", bad: n => n + " .pacnew file" + (n > 1 ? "s" : "") + " to merge", action: "Merge" },
                { key: "orphans", title: "Unused packages", ok: "None detected", bad: n => n + " orphan package" + (n > 1 ? "s" : ""), action: "Remove" },
                { key: "reboot", title: "Kernel", ok: "Running installed kernel", bad: n => "Updated: reboot to load new kernel", action: "" }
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
                BarText { text: "Check when Settings opens (every 6h) and notify when updates are available."; font.pixelSize: 11; color: Theme.fgVariant }
            }
            Switch { checked: Prefs.autoUpdates; onToggled: Prefs.autoUpdates = !checked }
        }
    }
}
