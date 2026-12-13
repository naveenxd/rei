import QtQuick
import QtQuick.Layouts
import qs
import qs.bar
import qs.services

// Updates for rei and the system plus a few health checks: a headline with the one action, a tile
// per source (click to see what would change), and a row for each problem with its fix.
Card {
    id: card
    spacing: 8
    Component.onCompleted: Updates.checkIfStale()

    property string open: "" // source whose list is shown
    readonly property var r: Updates.results
    readonly property var sources: [["rei", "rei"], ["system", "Pacman"], ["aur", "AUR"], ["flatpak", "Flatpak"]]
    readonly property int systemCount: ["system", "aur", "flatpak"].reduce((n, k) => n + Math.max(0, r[k]?.n ?? 0), 0)
    readonly property int reiCount: Math.max(0, r.rei?.n ?? 0)
    readonly property int total: systemCount + reiCount
    readonly property bool unsure: sources.some(([k]) => r[k]?.n < 0)
    readonly property var problems: [
        r.failed?.n > 0 ? { key: "failed", text: "Failed: " + r.failed.items.join(", "), action: "Show" } : null,
        r.pacnew?.n > 0 ? { key: "pacnew", text: r.pacnew.n + " config files to merge (.pacnew)", action: "Merge" } : null,
        r.orphans?.n > 0 ? { key: "orphans", text: r.orphans.n + " packages nothing needs any more", action: "Remove" } : null,
        r.reboot ? { key: "", text: "Restart to use the updated kernel", action: "" } : null
    ].filter(Boolean)

    component Pill: Rectangle {
        id: pill
        property string label
        property bool strong: false
        signal clicked()
        implicitWidth: pillText.implicitWidth + 26
        implicitHeight: 30
        radius: 15
        color: strong ? Theme.primary : pillArea.containsMouse ? Theme.surfaceAlt : Theme.surface
        BarText {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            font.pixelSize: 11
            font.bold: true
            color: pill.strong ? Theme.fgOnPrimary : Theme.fg
        }
        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    // Headline
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: card.total > 0 ? Theme.primaryContainer : Theme.surface
            Symbol { anchors.centerIn: parent; icon: "refresh"; color: card.total > 0 ? Theme.fgOnPrimaryContainer : Theme.fgVariant }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            BarText {
                text: Updates.checking ? "Checking for updates…"
                    : card.total > 0 ? card.total + " update" + (card.total > 1 ? "s" : "") + " available"
                    : !Updates.checkedAt ? "Updates" : card.unsure ? "Could not check everything" : "Everything is up to date"
                font.pixelSize: 15
                font.bold: true
            }
            BarText {
                text: Updates.checking ? "This takes about half a minute"
                    : Updates.checkedAt ? "Last checked at " + Qt.formatTime(Updates.checkedAt, "HH:mm") : "Not checked yet"
                font.pixelSize: 11
                color: Theme.fgVariant
            }
        }
        Pill { label: "Check again"; visible: !Updates.checking; onClicked: Updates.check() }
        Pill { label: "Update rei"; strong: card.systemCount === 0; visible: card.reiCount > 0; onClicked: Updates.run("rei") }
        Pill { label: "Update system"; strong: true; visible: card.systemCount > 0; onClicked: Updates.run("system") }
    }

    // One tile per source
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: card.sources
            Rectangle {
                id: tile
                required property var modelData
                readonly property var res: card.r[modelData[0]]
                readonly property bool more: (res?.n ?? 0) > 0
                visible: res !== undefined || Updates.checking
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 46
                radius: Theme.rSmall
                color: card.open === modelData[0] ? Theme.primaryContainer : tileArea.containsMouse && more ? Theme.surfaceAlt : Theme.surface

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 0
                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: !tile.res ? "…" : tile.res.n < 0 ? "!" : tile.res.n === 0 ? "✓" : tile.res.n
                        font.pixelSize: 16
                        font.bold: true
                        color: tile.res?.n < 0 ? Theme.error : card.open === tile.modelData[0] ? Theme.fgOnPrimaryContainer : tile.more ? Theme.primary : Theme.fgVariant
                    }
                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: tile.modelData[1]
                        font.pixelSize: 10
                        color: card.open === tile.modelData[0] ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                    }
                }
                MouseArea {
                    id: tileArea
                    anchors.fill: parent
                    enabled: tile.more
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.open = card.open === tile.modelData[0] ? "" : tile.modelData[0]
                }
            }
        }
    }

    // What the selected source would change
    Rectangle {
        readonly property var items: card.r[card.open]?.items ?? []
        visible: items.length > 0
        Layout.fillWidth: true
        implicitHeight: names.implicitHeight + 20
        radius: Theme.rSmall
        color: Theme.bg
        ColumnLayout {
            id: names
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 3
            Repeater {
                model: parent.parent.items.slice(0, 10)
                BarText {
                    required property string modelData
                    Layout.fillWidth: true
                    text: modelData
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
            BarText {
                readonly property int rest: (card.r[card.open]?.n ?? 0) - 10
                visible: rest > 0
                text: "and " + rest + " more"
                font.pixelSize: 11
                color: Theme.outline
            }
        }
    }

    Repeater {
        model: card.problems
        RowLayout {
            id: problem
            required property var modelData
            Layout.fillWidth: true
            spacing: 10
            Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: problem.modelData.key === "failed" ? Theme.error : Theme.tertiary }
            BarText {
                Layout.fillWidth: true
                text: problem.modelData.text
                font.pixelSize: 11
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Pill { label: problem.modelData.action; visible: problem.modelData.action !== ""; implicitHeight: 22; onClicked: Updates.run(problem.modelData.key) }
        }
    }
}
