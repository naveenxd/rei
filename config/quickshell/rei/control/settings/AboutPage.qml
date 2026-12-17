import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control
import qs.services

// About: the rei mark beside the distro's ("collab") or with its Japanese titling ("minimal"),
// then system information gathered once when the page opens.
Page {
    id: page
    title: "About"
    Component.onCompleted: Updates.checkReiIfStale()
    readonly property var info: ShellState.sysinfo
    // Nothing shows until the first answer: an empty page would jump as the values land.
    opacity: Object.keys(info).length ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    readonly property bool collab: Prefs.aboutStyle !== "minimal"
    readonly property string distro: info.OS ?? ""
    readonly property string repo: "github.com/naveenxd/rei"

    Process {
        running: !ShellState.sysinfoAt || Date.now() - ShellState.sysinfoAt > 30000
        command: [Quickshell.shellDir + "/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                for (const l of text.split("\n").filter(Boolean)) { const [k, v] = l.split("\t"); o[k] = v; }
                ShellState.sysinfo = o; // refreshed at most every 30 s across Home/About
                ShellState.sysinfoAt = Date.now();
            }
        }
    }

    // Vendor boilerplate out, so the value fits half a card. Copy still gets the full strings.
    function shortCpu(s) { return (s ?? "").replace(/\((R|TM)\)| CPU| @ [\d.]+GHz|\d+th Gen /g, ""); }
    function shortGpu(s) {
        const m = (s ?? "").match(/^(\S+).*\[([^\]]+)\]/);
        return m ? m[1] + " " + m[2] : (s ?? "").replace(/ \(rev .*\)$/, "");
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool strong: false
        signal clicked()
        implicitWidth: chipText.implicitWidth + 24
        implicitHeight: 30
        radius: Theme.rSmall
        color: strong ? Theme.primary : Theme.surface
        BarText {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            font.pixelSize: 11
            font.weight: (chip.strong) ? Font.DemiBold : Font.Normal
            color: chip.strong ? Theme.fgOnPrimary : Theme.fg
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component Divider: Rectangle {
        implicitWidth: 1
        implicitHeight: 90
        color: Theme.outlineVariant
    }

    component Wordmark: ColumnLayout {
        spacing: 8
        RowLayout {
            spacing: 10
            BarText { text: "rei"; font.pixelSize: 46; font.weight: Font.DemiBold; font.letterSpacing: 8 }
            ReiArt { name: "zero"; size: 46; color: Theme.fg }
        }
        ReiArt { name: "kana"; size: 14; color: Theme.fgVariant }
    }

    // Both cards share one header and four rows, so they line up.
    component Spec: Card {
        id: spec
        property string title
        property string sub
        property string icon
        property bool distroIcon: false
        property var rows: []
        Layout.preferredWidth: 1 // equal halves
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            spacing: 12
            Item {
                implicitWidth: 40
                implicitHeight: 40
                DistroGlyph { visible: spec.distroIcon; size: 40; glyphSize: 34; color: "transparent"; ink: Theme.primary }
                Rectangle {
                    visible: !spec.distroIcon
                    anchors.fill: parent
                    radius: Theme.rSmall
                    color: Theme.surface
                    Symbol { anchors.centerIn: parent; icon: spec.icon; color: Theme.primary; font.pixelSize: 22 }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                BarText { Layout.fillWidth: true; text: spec.title; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight }
                BarText { Layout.fillWidth: true; text: spec.sub; font.pixelSize: 11; color: Theme.fgVariant; elide: Text.ElideRight }
            }
        }
        Repeater {
            model: spec.rows
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                BarText { text: modelData[0]; color: Theme.fgVariant }
                BarText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: modelData[1] || "–"
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }
    }

    component Usage: Card {
        id: use
        property string label
        property string value
        property real frac: 0
        Layout.preferredWidth: 1
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            BarText { Layout.fillWidth: true; text: use.label; color: Theme.fgVariant; font.pixelSize: 11 }
            BarText { text: use.value || "–"; font.pixelSize: 11; font.weight: Font.DemiBold }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Theme.surfaceAlt
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, use.frac))
                height: parent.height
                radius: 3
                color: use.frac > 0.85 ? Theme.error : Theme.primary
            }
        }
    }

    Segmented {
        Layout.alignment: Qt.AlignRight
        Layout.preferredWidth: 200
        implicitHeight: 30
        current: page.collab ? "collab" : "minimal"
        options: [{ value: "collab", label: "Collab" }, { value: "minimal", label: "Minimal" }]
        onSelected: v => Prefs.aboutStyle = v
    }

    // Hero: rei × distro
    RowLayout {
        visible: page.collab
        Layout.alignment: Qt.AlignHCenter
        spacing: 30
        RowLayout {
            spacing: 18
            ReiArt { size: 92; color: Theme.fg }
            Wordmark {}
        }
        Divider {}
        RowLayout {
            spacing: 14
            DistroGlyph { size: 88; glyphSize: 80; color: "transparent"; ink: Theme.fg }
            ColumnLayout {
                spacing: 2
                BarText { text: page.distro.split(" ")[0]; font.pixelSize: 30; font.weight: Font.DemiBold }
                BarText {
                    text: [page.distro.split(" ").slice(1).join(" "), (page.info.Kernel ?? "").split("-")[0]].filter(Boolean).join(" · ")
                    font.pixelSize: 11
                    color: Theme.fgVariant
                }
            }
        }
    }

    // Hero: rei alone
    RowLayout {
        visible: !page.collab
        Layout.alignment: Qt.AlignHCenter
        spacing: 30
        ReiArt { size: 110; color: Theme.fg }
        Divider { implicitHeight: 100 }
        ColumnLayout {
            spacing: 10
            Wordmark {}
            BarText {
                Layout.preferredWidth: 360
                wrapMode: Text.WordWrap
                text: "A minimal Hyprland + Quickshell desktop that themes itself from your wallpaper."
                color: Theme.fgVariant
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 8
        Chip {
            label: Updates.step === "rei" ? "rei: Updating…"
                : Updates.checkingRei || !Updates.results.rei ? "rei: Checking…"
                : Updates.reiCount > 0 ? "rei: " + Updates.reiCount + " update" + (Updates.reiCount > 1 ? "s" : "")
                : (Updates.results.rei?.n ?? 0) < 0 ? "rei: Check failed"
                : "rei: Up to date"
            strong: Updates.reiCount > 0
            onClicked: ShellState.settingsTab = 9
        }
        Chip { label: "Active development"; strong: true }
        Chip {
            label: page.repo
            onClicked: {
                ShellState.settingsOpen = false;
                Quickshell.execDetached(["xdg-open", "https://" + page.repo]);
            }
        }
        Chip {
            label: copied.running ? "Copied" : "Copy info"
            onClicked: {
                const rows = Object.entries(page.info).filter(([k]) => !k.endsWith("%"));
                Quickshell.execDetached(["wl-copy", rows.map(([k, v]) => k + ": " + v).join("\n")]);
                copied.restart();
            }
            Timer { id: copied; interval: 1500 }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Spec {
            title: page.collab ? "Software" : page.distro
            sub: page.collab ? page.distro : (page.info.User ?? "") + "@" + (page.info.Host ?? "")
            icon: "device-desktop"
            distroIcon: !page.collab
            rows: [["Kernel", page.info.Kernel], ["Hyprland", page.info.Hyprland],
                ["Quickshell", page.info.Quickshell], ["Shell memory", page.info["Shell memory"]]]
        }
        Spec {
            title: "Hardware"
            sub: (page.info.User ?? "") && (page.collab ? page.info.User + "@" + page.info.Host : "This machine")
            icon: "cpu"
            rows: [["CPU", page.shortCpu(page.info.CPU)], ["GPU", page.shortGpu(page.info.GPU)],
                ["Memory", (page.info.Memory ?? "").split(" / ")[1]], ["Uptime", page.info.Uptime]]
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Usage { label: "Memory"; value: page.info.Memory ?? ""; frac: Number(page.info["Memory%"] ?? 0) }
        Usage { label: "Disk /"; value: page.info.Disk ?? ""; frac: Number(page.info["Disk%"] ?? 0) }
        Usage { visible: page.info.Zram !== undefined; label: "Zram"; value: page.info.Zram ?? ""; frac: Number(page.info["Zram%"] ?? 0) }
    }
}
