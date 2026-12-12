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

// Keyboard-driven launcher with three separate looks, one per mode (no tabs: each opens from its
// own key): apps as a compact list, clipboard as a list with a preview pane, emoji as a grid.
// Loaded only while ShellState.launcherMode is set (see shell.qml).
PanelWindow {
    id: win
    readonly property string mode: ShellState.launcherMode
    property var clips: []   // "id\tpreview" lines from cliphist
    property var emojis: []  // "<emoji> <name> <keywords>" lines
    readonly property string query: search.text.trim().toLowerCase()
    property int current: 0
    readonly property int emojiColumns: 9
    // Each mode has its own accent so the three feel like separate tools.
    readonly property color accent: mode === "clipboard" ? Theme.tertiary : mode === "emoji" ? Theme.secondary : Theme.primary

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
    onResultsChanged: current = 0

    function move(by) {
        if (results.length) current = Math.max(0, Math.min(results.length - 1, current + by));
    }

    // Selected clipboard entry: text preview, or an image thumbnail made out of process
    // (cliphist decode | magick), cached by entry.
    readonly property string currentClip: mode === "clipboard" ? (results[current] ?? "") : ""
    readonly property string clipText: currentClip.slice(currentClip.indexOf("\t") + 1)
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

    implicitWidth: mode === "clipboard" ? 780 : mode === "emoji" ? 560 : 560
    implicitHeight: mode === "apps" ? 470 : 500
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
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Header: a mode badge and the search field; clipboard adds its count and wipe.
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: Theme.rNormal
                    color: Qt.alpha(win.accent, 0.22)
                    BarText {
                        anchors.centerIn: parent
                        // md-apps / md-clipboard_text_clock / md-emoticon_happy
                        text: String.fromCodePoint(win.mode === "apps" ? 0xf003b : win.mode === "clipboard" ? 0xf1ad2 : 0xf01f5)
                        font.pixelSize: 20
                        color: win.accent
                    }
                }

                SearchField {
                    id: search
                    Layout.fillWidth: true
                    implicitHeight: 44
                    glyph: 0xf0349
                    textSize: 14
                    placeholder: win.mode === "apps" ? "Search apps" : win.mode === "clipboard" ? "Search clipboard history" : "Search emoji"
                    onKeyPressed: event => {
                        const grid = win.mode === "emoji";
                        if (event.key === Qt.Key_Escape) win.close();
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.activate(win.current);
                        else if (event.key === Qt.Key_Down) win.move(grid ? win.emojiColumns : 1);
                        else if (event.key === Qt.Key_Up) win.move(grid ? -win.emojiColumns : -1);
                        else if (grid && event.key === Qt.Key_Right) win.move(1);
                        else if (grid && event.key === Qt.Key_Left) win.move(-1);
                        else if (event.key === Qt.Key_Tab) win.move(1);
                        else if (event.key === Qt.Key_Backtab) win.move(-1);
                        else return;
                        event.accepted = true;
                    }
                }

                Pill {
                    visible: win.mode === "clipboard" && win.clips.length > 0
                    implicitHeight: 44
                    interactive: true
                    onClicked: {
                        Quickshell.execDetached(["sh", "-c", "cliphist wipe; rm -rf \"$HOME/.cache/rei/clip\""]);
                        win.clips = [];
                    }
                    BarText {
                        text: String.fromCodePoint(0xf05e9) // md-delete_sweep
                        font.pixelSize: 18
                        color: Theme.error
                    }
                }
            }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: win.mode === "apps" ? appsView : win.mode === "clipboard" ? clipView : emojiView
            }

            // Footer hint.
            BarText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 10
                color: Theme.outline
                text: win.results.length === 0
                    ? (win.mode === "clipboard" && win.clips.length === 0 ? "Clipboard history is empty" : "No results")
                    : win.mode === "apps" ? "Enter launch  ·  ↑↓ move  ·  Esc close"
                    : win.mode === "clipboard" ? win.results.length + " entries  ·  Enter copy  ·  Esc close"
                    : "Enter copy  ·  arrows move  ·  Esc close"
            }
        }
    }

    // --- Apps: icon list ---
    Component {
        id: appsView
        ListView {
            id: list
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: win.results
            currentIndex: win.current

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 48
                radius: Theme.rNormal
                color: ListView.isCurrentItem ? Theme.surface : "transparent"

                Rectangle {
                    visible: row.ListView.isCurrentItem
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    width: 3
                    height: 20
                    radius: 2
                    color: Theme.primary
                }
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 14
                    IconImage {
                        implicitSize: 30
                        source: row.modelData.icon.startsWith("/") ? "file://" + row.modelData.icon
                            : Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        BarText {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.bold: row.ListView.isCurrentItem
                        }
                        BarText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: row.modelData.genericName || row.modelData.comment
                            elide: Text.ElideRight
                            font.pixelSize: 10
                            color: Theme.fgVariant
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: win.current = row.index
                    onClicked: win.activate(row.index)
                }
            }
        }
    }

    // --- Clipboard: entries left, preview right ---
    Component {
        id: clipView
        RowLayout {
            spacing: 12
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                model: win.results
                currentIndex: win.current

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool image: /\[\[ binary data /.test(modelData)
                    width: ListView.view.width
                    height: 40
                    radius: Theme.rSmall
                    color: ListView.isCurrentItem ? Theme.primaryContainer : Theme.layer1
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        BarText {
                            text: String.fromCodePoint(row.image ? 0xf02e9 : 0xf09ed) // md-image / md-text_short
                            color: row.ListView.isCurrentItem ? Theme.fgOnPrimaryContainer : Theme.outline
                        }
                        BarText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: row.modelData.slice(row.modelData.indexOf("\t") + 1).replace(/\s+/g, " ")
                            color: row.ListView.isCurrentItem ? Theme.fgOnPrimaryContainer : Theme.fg
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.current = row.index
                        onClicked: win.activate(row.index)
                    }
                }
            }
            Rectangle {
                Layout.preferredWidth: 280
                Layout.fillHeight: true
                radius: Theme.rNormal
                color: Theme.layer1
                visible: win.currentClip !== ""

                Image {
                    visible: win.clipIsImage
                    anchors.fill: parent
                    anchors.margins: 10
                    source: win.clipThumb
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    sourceSize.width: 260
                }
                BarText {
                    visible: win.clipIsImage && win.clipThumb === ""
                    anchors.centerIn: parent
                    text: "Loading…"
                    color: Theme.outline
                }
                BarText {
                    visible: !win.clipIsImage
                    anchors.fill: parent
                    anchors.margins: 14
                    text: win.clipText
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: Theme.fgVariant
                }
            }
        }
    }

    // --- Emoji: big grid, name of the selected one below ---
    Component {
        id: emojiView
        ColumnLayout {
            spacing: 8
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                cellWidth: Math.floor(width / win.emojiColumns)
                cellHeight: cellWidth
                model: win.results
                currentIndex: win.current

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: Theme.rSmall
                        color: cell.GridView.isCurrentItem ? Theme.primaryContainer : hit.containsMouse ? Theme.layer1 : "transparent"
                        border.width: cell.GridView.isCurrentItem ? 1 : 0
                        border.color: Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.split(" ")[0]
                        font.pixelSize: 26
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.current = cell.index
                        onClicked: win.activate(cell.index)
                    }
                }
            }
            BarText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.bold: true
                text: {
                    const e = win.results[win.current] ?? "";
                    return e.slice(e.indexOf(" ") + 1);
                }
            }
        }
    }
}
