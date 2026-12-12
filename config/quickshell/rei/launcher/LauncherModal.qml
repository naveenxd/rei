import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.bar
import qs.control

// Keyboard-driven launcher: apps, clipboard (cliphist), emoji.
// Loaded only while ShellState.launcherMode is set (see shell.qml).
PanelWindow {
    id: win
    readonly property string mode: ShellState.launcherMode
    readonly property var modes: [
        { id: "apps", label: "Apps", glyph: 0xf003b },       // md-apps
        { id: "clipboard", label: "Clipboard", glyph: 0xf014c }, // md-clipboard_text
        { id: "emoji", label: "Emoji", glyph: 0xf0785 }      // md-emoticon_outline
    ]
    property var clips: []   // "id\tpreview" lines from cliphist
    property var emojis: []  // "<emoji> <name> <keywords>" lines
    readonly property string query: search.text.trim().toLowerCase()

    // Higher is better; 0 = no match. Subsequence match catches "ffx" -> "Firefox".
    function score(e, q) {
        const name = e.name.toLowerCase();
        if (name.startsWith(q)) return 100;
        if (name.split(/[\s-]/).some(w => w.startsWith(q))) return 90;
        if (name.includes(q)) return 80;
        if (e.genericName.toLowerCase().includes(q)) return 60;
        if (e.keywords.some(k => k.toLowerCase().includes(q))) return 50;
        let i = 0;
        for (const ch of name) if (ch === q[i]) i++;
        return i === q.length ? 20 : 0;
    }

    readonly property var results: {
        const q = query;
        if (mode === "apps") {
            const apps = DesktopEntries.applications.values.filter(e => !e.noDisplay);
            if (!q) return apps.sort((a, b) => a.name.localeCompare(b.name));
            return apps.map(e => ({ e, s: score(e, q) })).filter(r => r.s > 0)
                .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name)).map(r => r.e);
        }
        const list = mode === "clipboard" ? clips : emojis;
        return q ? list.filter(l => l.toLowerCase().includes(q)) : list;
    }

    // Selected clipboard image: thumbnail made out of process (cliphist decode | magick), cached by entry.
    readonly property string currentClip: mode === "clipboard" ? (results[list.currentIndex] ?? "") : ""
    readonly property bool clipIsImage: /\[\[ binary data .* (png|jpe?g|webp|gif|bmp) \d+x\d+ \]\]$/.test(currentClip)
    property string clipThumb: ""
    readonly property string clipTarget: clipIsImage ? Quickshell.env("HOME") + "/.cache/rei/clip/" + Qt.md5(currentClip) + ".jpg" : ""
    onClipTargetChanged: { clipThumb = ""; makeThumb(); }
    function makeThumb() {
        // One at a time; a selection change while running is picked up in onExited.
        if (!clipTarget || thumbProc.running) return;
        thumbProc.target = clipTarget;
        thumbProc.command = ["sh", "-c", 'mkdir -p "${2%/*}"; [ -s "$2" ] || printf "%s" "$1" | cliphist decode | magick - -thumbnail "400x400>" "$2"',
            "sh", currentClip, clipTarget];
        thumbProc.running = true;
    }

    function close() { ShellState.launcherMode = ""; }

    function activate(index) {
        const item = results[index];
        if (item === undefined) return;
        if (mode === "apps") item.execute();
        else if (mode === "clipboard")
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", item]);
        else Quickshell.execDetached(["wl-copy", item.split(" ")[0]]);
        close();
    }

    implicitWidth: 640
    implicitHeight: 480
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: true
        windows: [win]
        onCleared: win.close()
    }

    Process {
        running: win.mode === "clipboard"
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: win.clips = text.split("\n").filter(Boolean) }
    }
    Process {
        id: thumbProc
        property string target
        onExited: code => {
            if (target !== win.clipTarget) win.makeThumb();
            else if (code === 0) win.clipThumb = "file://" + target;
        }
    }
    FileView {
        path: win.mode === "emoji" ? Quickshell.shellDir + "/launcher/emoji.txt" : ""
        onLoaded: win.emojis = text().split("\n").filter(Boolean)
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.surfaceAlt

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: win.modes
                    Pill {
                        id: tabPill
                        required property var modelData
                        readonly property bool current: win.mode === modelData.id
                        interactive: true
                        color: current ? Theme.primary : hovered ? Theme.surfaceAlt : "transparent"
                        onClicked: { ShellState.launcherMode = modelData.id; search.text = ""; }
                        BarText {
                            text: String.fromCodePoint(tabPill.modelData.glyph)
                            font.pixelSize: 15
                            color: tabPill.current ? Theme.fgOnPrimary : Theme.fg
                        }
                        BarText {
                            text: tabPill.modelData.label
                            color: tabPill.current ? Theme.fgOnPrimary : Theme.fg
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Pill {
                    visible: win.mode === "clipboard" && win.clips.length > 0
                    interactive: true
                    onClicked: {
                        Quickshell.execDetached(["sh", "-c", "cliphist wipe; rm -rf \"$HOME/.cache/rei/clip\""]);
                        win.clips = [];
                    }
                    BarText {
                        text: String.fromCodePoint(0xf05e9) + "  Wipe history" // md-delete_sweep
                        color: Theme.primary
                        font.pixelSize: 11
                    }
                }
            }

            SearchField {
                id: search
                Layout.fillWidth: true
                placeholder: win.mode === "apps" ? "Search apps" : win.mode === "clipboard" ? "Search clipboard" : "Search emoji"
                onTextChanged: list.currentIndex = 0
                onKeyPressed: event => {
                    if (event.key === Qt.Key_Escape) win.close();
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.activate(list.currentIndex);
                    else if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier))) list.incrementCurrentIndex();
                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) list.decrementCurrentIndex();
                    else return;
                    event.accepted = true;
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    model: win.results

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool isApp: win.mode === "apps"

                        width: ListView.view.width
                        height: 40
                        radius: Theme.rSmall
                        color: ListView.isCurrentItem ? Theme.surfaceAlt : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            IconImage {
                                visible: row.isApp
                                implicitSize: 24
                                source: !row.isApp ? "" : row.modelData.icon.startsWith("/") ? "file://" + row.modelData.icon
                                    : Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                            }
                            BarText {
                                visible: win.mode === "emoji"
                                text: win.mode === "emoji" ? row.modelData.split(" ")[0] : ""
                                font.pixelSize: 20
                            }
                            BarText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: row.isApp ? row.modelData.name
                                    : win.mode === "clipboard" ? row.modelData.slice(row.modelData.indexOf("\t") + 1)
                                    : row.modelData.slice(row.modelData.indexOf(" ") + 1)
                            }
                            BarText {
                                visible: row.isApp && text !== ""
                                text: row.isApp ? row.modelData.genericName : ""
                                color: Theme.outline
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: list.currentIndex = row.index
                            onClicked: win.activate(row.index)
                        }
                    }
                }

                Rectangle {
                    visible: win.clipIsImage
                    Layout.preferredWidth: 220
                    Layout.fillHeight: true
                    radius: Theme.rSmall
                    color: Theme.surface

                    Image {
                        anchors.fill: parent
                        anchors.margins: 8
                        source: win.clipThumb
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: false
                        sourceSize.width: 204
                    }
                    BarText {
                        anchors.centerIn: parent
                        visible: win.clipThumb === ""
                        text: "Loading…"
                        color: Theme.outline
                    }
                }
            }

            BarText {
                visible: list.count === 0
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 20
                text: win.mode === "clipboard" && win.clips.length === 0 ? "Clipboard history is empty" : "No results"
                color: Theme.outline
            }
        }
    }
}
