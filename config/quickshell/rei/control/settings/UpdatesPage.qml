import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import qs
import qs.bar
import qs.control
import qs.services

// Arch Update Manager: flat children of Page (never nested ColumnLayouts) so every Card and
// RowLayout fills page.width - 12 cleanly. Clicking a source opens its dedicated sub-page.
Page {
    id: page
    title: ""
    spacing: 12
    Component.onCompleted: { Updates.checkIfStale(); Updates.checkRei(); }

    property string subPage: "" // "" = overview | "rei" | "system" | "aur" | "flatpak"
    readonly property var r: Updates.results
    readonly property var restart: /^(linux(-lts|-zen|-hardened|-rt.*|-cachyos.*)?|linux-firmware.*|systemd|glibc|mesa|nvidia.*|intel-ucode|amd-ucode|hyprland|aquamarine|quickshell.*)$/

    readonly property var sourceMeta: ({
        rei:     { icon: "git-branch", name: "rei",     packages: false, note: Updates.reiHead ? "Dotfiles & shell  ·  At " + Updates.reiHead : "Dotfiles and Quickshell desktop" },
        system:  { icon: "download",   name: "Pacman",  packages: true,  note: "Official Arch repositories" },
        aur:     { icon: "terminal-2", name: "AUR",     packages: true,  note: (Updates.aurHelper ? Updates.aurHelper + "  ·  " : "") + "Community packages (review PKGBUILDs in terminal)" },
        flatpak: { icon: "database",   name: "Flatpak", packages: true,  note: "Sandboxed desktop applications" }
    })

    readonly property var detailMeta: page.sourceMeta[page.subPage] ?? page.sourceMeta.system
    readonly property var detailRes: page.r[page.subPage]
    readonly property int detailCount: detailRes?.n ?? 0
    readonly property int detailSelCount: detailMeta.packages ? Updates.selectedPkgCount(page.subPage) : detailCount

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
            font.weight: Font.DemiBold
            color: pill.strong ? Theme.fgOnPrimary : pill.accent ? Theme.fgOnPrimaryContainer : Theme.fg
        }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // Overview source row: clicking opens the source's dedicated sub-page.
    component SourceRow: ColumnLayout {
        id: src
        property string key
        property bool last: false
        readonly property var meta: page.sourceMeta[key]
        readonly property var res: page.r[key]
        readonly property int n: res?.n ?? 0
        readonly property int itemCount: (res?.items ?? []).length
        readonly property int selCount: meta.packages ? Updates.selectedPkgCount(key) : (Updates.isSelected(key) ? n : 0)
        readonly property bool isRunning: Updates.step === key
        readonly property string stepState: Updates.stepStatus[key] ?? ""
        visible: res !== undefined || (Updates.checking && key !== "rei")
        Layout.fillWidth: true
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 58
            radius: Theme.rSmall
            color: rowArea.containsMouse ? Theme.surface : "transparent"

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 12

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 34
                    radius: 17
                    color: src.n > 0 ? Theme.primaryContainer : Theme.surface
                    border.width: src.n > 0 ? 0 : 1
                    border.color: Theme.outlineVariant
                    Symbol {
                        anchors.centerIn: parent
                        icon: src.stepState === "ok" ? "check"
                            : src.stepState === "failed" ? "x"
                            : src.stepState === "running" ? "refresh"
                            : src.meta.icon
                        font.pixelSize: 17
                        color: src.stepState === "failed" || src.n < 0 ? Theme.error
                            : src.n > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                        RotationAnimation on rotation { running: src.stepState === "running"; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 1
                    BarText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: src.meta.name; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    BarText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: src.meta.note + (src.key === "system" && page.rebootHits(src.res?.items) > 0
                            ? "  ·  " + page.rebootHits(src.res?.items) + " require reboot ↻" : "")
                        font.pixelSize: 11
                        color: Theme.fgVariant
                        elide: Text.ElideRight
                    }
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
                            : (src.meta.packages && src.itemCount > 0 && src.selCount !== src.itemCount ? src.selCount + "/" : "")
                                + src.n + (src.meta.packages ? " update" + (src.n > 1 ? "s" : "") : " commit" + (src.n > 1 ? "s" : ""))
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: src.n < 0 ? Theme.error : src.n > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                    }
                }

                Symbol { icon: "chevron-right"; color: Theme.fgVariant }
            }

            MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.subPage = src.key
            }
        }

        Rectangle { visible: !src.last; Layout.fillWidth: true; Layout.leftMargin: 12; Layout.rightMargin: 12; implicitHeight: 1; color: Theme.outlineVariant }
    }

    // =========================================================================
    // OVERVIEW (subPage === "")
    // =========================================================================
    RowLayout {
        visible: page.subPage === ""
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
        BarText { Layout.fillWidth: true; text: "Updates"; font.pixelSize: 18; font.weight: Font.DemiBold }
        Pill { visible: !Updates.checking; label: "Check now"; onClicked: Updates.check() }
    }

    Card {
        visible: page.subPage === "" && Updates.checkedAt !== null && (!Updates.isArch || !Updates.hasCheckupdates)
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

    Card {
        visible: page.subPage === ""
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
                Layout.minimumWidth: 0
                spacing: 2
                BarText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    readonly property var names: ({ system: "Pacman", aur: "AUR", flatpak: "Flatpak", rei: "rei" })
                    text: Updates.applying ? "Updating " + (names[Updates.step] ?? "") + "…" : Updates.headline
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                BarText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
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
                label: "In terminal"
                onClicked: Updates.run(Updates.systemCount > 0 ? "system" : "rei")
            }
            Pill {
                visible: Updates.total > 0 || Updates.applying
                label: Updates.applying ? "Updating…" : "Update all (" + Updates.total + ")"
                strong: Updates.total > 0 && !Updates.applying
                opacity: strong || Updates.applying ? 1 : 0.5
                onClicked: { Updates.selectAll(true); Updates.apply(); }
            }
        }
    }

    BarText { visible: page.subPage === ""; Layout.topMargin: 4; text: "Sources"; font.weight: Font.DemiBold; font.pixelSize: 13 }
    Card {
        visible: page.subPage === ""
        spacing: 0
        SourceRow { key: "rei" }
        SourceRow { key: "system" }
        SourceRow { key: "aur"; last: !Updates.hasFlatpak }
        SourceRow { key: "flatpak"; visible: Updates.hasFlatpak; last: true }
    }

    // =========================================================================
    // SUB-PAGE (subPage !== "")
    // =========================================================================
    RowLayout {
        visible: page.subPage !== ""
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: 17
            color: subBackArea.containsMouse ? Theme.surfaceAlt : Theme.surface
            border.width: 1
            border.color: Theme.outlineVariant
            Symbol { anchors.centerIn: parent; icon: "chevron-right"; rotation: 180; font.pixelSize: 18; color: Theme.fgVariant }
            MouseArea { id: subBackArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.subPage = "" }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            BarText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: page.detailMeta.name; font.pixelSize: 18; font.weight: Font.DemiBold; elide: Text.ElideRight }
            BarText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: page.detailMeta.note; font.pixelSize: 11; color: Theme.fgVariant; elide: Text.ElideRight }
        }
        Pill {
            visible: page.detailMeta.packages && page.detailCount > 0 && !Updates.applying
            label: page.detailSelCount === page.detailCount ? "Select none" : "Select all"
            onClicked: Updates.toggle(page.subPage)
        }
        Pill {
            visible: page.detailCount > 0 && !Updates.applying
            label: "In terminal"
            onClicked: Updates.run(page.subPage === "rei" ? "rei" : "system")
        }
        Pill {
            visible: page.detailCount > 0 || Updates.step === page.subPage
            label: Updates.step === page.subPage ? "Updating…"
                : page.detailMeta.packages ? "Update (" + page.detailSelCount + ")" : "Update rei"
            strong: page.detailSelCount > 0 && !Updates.applying
            opacity: strong || Updates.applying ? 1 : 0.5
            onClicked: {
                if (page.detailSelCount > 0 && !Updates.applying) Updates.apply([page.subPage]);
            }
        }
    }

    Card {
        visible: page.subPage !== ""
        spacing: 6

        BarText {
            visible: page.detailCount === 0
            text: !page.detailRes ? "Checking…" : "Everything in " + page.detailMeta.name + " is up to date."
            color: Theme.fgVariant
        }
        BarText {
            visible: page.detailCount < 0
            text: "Could not check " + page.detailMeta.name + " updates."
            color: Theme.error
        }

        RowLayout {
            visible: page.detailMeta.packages && page.detailCount > 0
            Layout.fillWidth: true
            spacing: 10
            BarText { Layout.preferredWidth: 18; text: "" }
            BarText { Layout.fillWidth: true; text: "Package"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.outline }
            BarText { Layout.preferredWidth: 120; text: "Installed"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.outline; elide: Text.ElideRight }
            BarText { Layout.preferredWidth: 130; text: "Available"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.outline; elide: Text.ElideRight }
        }

        Repeater {
            model: page.subPage !== "" && page.detailMeta.packages && page.detailCount > 0 ? (page.detailRes?.items ?? []) : []
            Rectangle {
                id: pkgRow
                required property string modelData
                readonly property var parts: modelData.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/) ?? [modelData, modelData, "", ""]
                readonly property string pkg: parts[1]
                readonly property string oldVer: parts[2]
                readonly property string newVer: parts[3]
                readonly property bool needsReboot: page.restart.test(pkg)
                readonly property bool checked: Updates.isPkgSelected(page.subPage, pkg)

                Layout.fillWidth: true
                implicitHeight: 32
                radius: 8
                color: pkgHover.hovered ? Theme.surface : "transparent"
                HoverHandler { id: pkgHover }

                RowLayout {
                    anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                    spacing: 10

                    Rectangle {
                        implicitWidth: 18
                        implicitHeight: 18
                        radius: 5
                        color: pkgRow.checked ? Theme.primary : "transparent"
                        border.width: pkgRow.checked ? 0 : 1.5
                        border.color: Theme.outline
                        opacity: Updates.applying ? 0.5 : 1
                        Symbol {
                            anchors.centerIn: parent
                            visible: pkgRow.checked
                            icon: "check"
                            font.pixelSize: 13
                            color: Theme.fgOnPrimary
                        }
                    }

                    BarText {
                        Layout.fillWidth: true
                        text: pkgRow.pkg + (pkgRow.needsReboot ? "  ↻" : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        font.weight: (pkgRow.checked) ? Font.DemiBold : Font.Normal
                        color: !pkgRow.checked ? Theme.outline : pkgRow.needsReboot ? Theme.tertiary : Theme.fg
                    }
                    BarText {
                        Layout.preferredWidth: 120
                        text: pkgRow.oldVer
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        color: Theme.outline
                    }
                    BarText {
                        Layout.preferredWidth: 130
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
                    onClicked: Updates.togglePkg(page.subPage, pkgRow.pkg)
                }
            }
        }

        Repeater {
            model: page.subPage !== "" && !page.detailMeta.packages && page.detailCount > 0 ? (page.detailRes?.items ?? []) : []
            BarText {
                required property string modelData
                Layout.fillWidth: true
                text: "•  " + modelData
                textFormat: Text.PlainText
                font.pixelSize: 12
                color: Theme.fg
                elide: Text.ElideRight
            }
        }
    }

    // =========================================================================
    // SHARED: Update log, System health, Auto-check
    // =========================================================================
    Card {
        visible: Updates.applying || Updates.log.length > 0
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            BarText { text: "Update log"; font.weight: Font.DemiBold; font.pixelSize: 13 }
            BarText {
                Layout.fillWidth: true
                text: Updates.applying ? "Running…"
                    : Updates.applyExit === 0 ? "Finished successfully"
                    : Updates.applyExit === 2 ? "Not started (lock busy)"
                    : Updates.applyExit > 0 ? "Failed — retry in terminal for interactive prompts" : ""
                font.pixelSize: 11
                color: Updates.applyExit > 0 && !Updates.applying ? Theme.error : Theme.fgVariant
                elide: Text.ElideRight
            }
            Pill {
                visible: Updates.applyExit > 0 && !Updates.applying
                label: "In terminal"
                implicitHeight: 24
                onClicked: Updates.run(page.subPage === "rei" ? "rei" : Updates.systemCount > 0 ? "system" : "rei")
            }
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
                QQC.ScrollBar.vertical: QQC.ScrollBar {
                    policy: logView.contentHeight > logView.height ? QQC.ScrollBar.AsNeeded : QQC.ScrollBar.AlwaysOff
                    width: 6
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: parent.pressed ? Theme.primary : parent.hovered ? Theme.fgVariant : Theme.surfaceAlt
                    }
                    background: Item {}
                }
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

    BarText { visible: page.subPage === ""; Layout.topMargin: 4; text: "System health"; font.weight: Font.DemiBold; font.pixelSize: 13 }
    Card {
        visible: page.subPage === ""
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
                    BarText { Layout.preferredWidth: 130; text: health.modelData.title; font.pixelSize: 12; font.weight: Font.DemiBold }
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

    Card {
        visible: page.subPage === ""
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                BarText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: "Check automatically"; font.pixelSize: 12; font.weight: Font.DemiBold }
                BarText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: "Check when Settings opens (every 6h) and notify when updates are available."; font.pixelSize: 11; color: Theme.fgVariant; wrapMode: Text.Wrap }
            }
            Switch {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                checked: Prefs.autoUpdates
                onToggled: Prefs.autoUpdates = !checked
            }
        }
    }
}
