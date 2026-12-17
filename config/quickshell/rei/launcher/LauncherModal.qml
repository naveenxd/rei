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
import "Calc.js" as Calc

// Spotlight-style launcher. One window, three tools that never mention each other (each opens from
// its own key): apps and files as one list, clipboard with a preview pane, emoji as a grid.
// Loaded only while ShellState.launcherMode is set (see shell.qml).
PanelWindow {
    id: win
    readonly property string mode: ShellState.launcherMode
    readonly property string home: Quickshell.env("HOME")
    property var clips: []   // "id\tpreview" lines from cliphist
    property var emojis: []  // "<emoji> <name> <keywords>" lines
    property var files: []   // paths from fd for the current query; directories end in "/"
    property var launchCounts: ({})
    readonly property string rawQuery: search.text.trim()
    readonly property string query: rawQuery.toLowerCase()
    readonly property bool isShell: mode === "apps" && rawQuery.startsWith(">")
    property int current: 0
    readonly property int emojiColumns: 10

    // Higher is better; 0 = no match. Subsequence match catches "ffx" -> "Firefox".
    function score(e, q) {
        const name = e.name.toLowerCase();
        let base = 0;
        if (name.startsWith(q)) base = 100;
        else if (name.split(/[\s-]/).some(w => w.startsWith(q))) base = 90;
        else if (name.includes(q)) base = 80;
        else if (e.genericName.toLowerCase().includes(q)) base = 60;
        else if (e.keywords.some(k => k.toLowerCase().includes(q))) base = 50;
        else {
            let i = 0;
            for (const ch of name) if (ch === q[i]) i++;
            if (i === q.length) base = 20;
        }
        return base ? base + Math.min(25, (launchCounts[e.id] ?? 0) * 3) : 0;
    }

    function recordLaunch(id) {
        if (!id) return;
        const next = Object.assign({}, launchCounts);
        next[id] = (next[id] ?? 0) + 1;
        launchCounts = next;
        launchFile.setText(JSON.stringify(next));
    }

    // Apps mode: `> cmd` runs a shell command, else { calc }, { app }, and { file } entries.
    readonly property var calcResult: mode === "apps" && !isShell ? Calc.calc(query) : null
    readonly property var appResults: {
        if (mode !== "apps") return [];
        if (isShell) {
            const cmd = rawQuery.slice(1).trim();
            return cmd ? [{ shell: cmd }] : [];
        }
        const q = query;
        const apps = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        if (!q) return apps.sort((a, b) => ((launchCounts[b.id] ?? 0) - (launchCounts[a.id] ?? 0)) || a.name.localeCompare(b.name)).map(e => ({ app: e }));
        return (calcResult ? [{ calc: calcResult }] : []).concat(
            apps.map(e => ({ e, s: score(e, q) })).filter(r => r.s > 0)
                .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
                .map(r => ({ app: r.e }))
        );
    }
    readonly property var results: {
        if (mode === "apps") return files.length ? appResults.concat(files.map(p => ({ file: p }))) : appResults;
        const q = query;
        if (mode === "clipboard") return q ? clips.filter(l => l.toLowerCase().includes(q)) : clips;
        return q ? emojis.filter(e => e.lower.includes(q)).map(e => e.line) : emojis.map(e => e.line);
    }
    readonly property int firstFile: mode === "apps" ? results.findIndex(r => r.file !== undefined) : -1
    onResultsChanged: if (current >= results.length) current = 0
    onQueryChanged: {
        current = 0;
        files = [];
        if (mode === "apps" && !isShell) fileDelay.restart();
    }

    function move(by) {
        if (results.length) current = Math.max(0, Math.min(results.length - 1, current + by));
    }

    function baseName(p) { return p.replace(/\/$/, "").split("/").pop(); }
    function folderOf(p) { return p.replace(/\/$/, "").replace(/\/[^/]*$/, "").replace(home, "~"); }
    function fileIcon(p) {
        if (p.endsWith("/")) return "folder";
        const ext = (p.match(/\.(\w+)$/)?.[1] ?? "").toLowerCase();
        if (/^(png|jpe?g|webp|gif|bmp|svg|avif|heic)$/.test(ext)) return "image-x-generic";
        if (/^(mp4|mkv|webm|mov|avi)$/.test(ext)) return "video-x-generic";
        if (/^(mp3|flac|ogg|opus|wav|m4a)$/.test(ext)) return "audio-x-generic";
        if (ext === "pdf") return "application-pdf";
        if (/^(zip|tar|gz|xz|zst|7z|rar)$/.test(ext)) return "package-x-generic";
        return "text-x-generic";
    }

    // Selected clipboard entry: text preview, or an image thumbnail made out of process
    // (cliphist decode | magick), cached by entry.
    readonly property string currentClip: mode === "clipboard" ? (results[current] ?? "") : ""
    // cliphist list flattens newlines; the full text comes from cliphist decode.
    property string clipText: ""
    onCurrentClipChanged: {
        clipText = currentClip.slice(currentClip.indexOf("\t") + 1);
        loadText();
    }
    function loadText() {
        // One at a time, like the thumbnails; a selection change while running is picked up in onExited.
        if (!currentClip || clipIsImage || textProc.running) return;
        textProc.clip = currentClip;
        textProc.command = ["sh", "-c", 'printf "%s" "$1" | cliphist decode | head -c 4000', "sh", currentClip];
        textProc.running = true;
    }
    readonly property var clipImage: currentClip.match(/\[\[ binary data (.*) (png|jpe?g|webp|gif|bmp) (\d+x\d+) \]\]$/)
    readonly property bool clipIsImage: clipImage !== null
    property string clipThumb: ""
    property bool clipFailed: false
    property var precacheQueue: []
    readonly property string clipTarget: clipIsImage ? home + "/.cache/rei/clip/" + Qt.md5(currentClip) + ".jpg" : ""
    onClipTargetChanged: { clipFailed = false; clipThumb = clipTarget ? "file://" + clipTarget : ""; }
    function makeThumb() {
        // One at a time; a selection change while running is picked up in onExited.
        if (!clipTarget || thumbProc.running) return;
        thumbProc.target = clipTarget;
        thumbProc.command = ["sh", "-c", 'umask 077; mkdir -p "${2%/*}"; [ -s "$2" ] || printf "%s" "$1" | cliphist decode | magick - -strip -thumbnail "360x360>" -quality 78 "$2"',
            "sh", currentClip, clipTarget];
        thumbProc.running = true;
    }
    function nextPrecache() {
        if (precacheProc.running || !precacheQueue.length) return;
        const entry = precacheQueue[0];
        precacheQueue = precacheQueue.slice(1);
        const target = home + "/.cache/rei/clip/" + Qt.md5(entry) + ".jpg";
        precacheProc.command = ["sh", "-c", 'umask 077; mkdir -p "${2%/*}"; [ -s "$2" ] || printf "%s" "$1" | cliphist decode | nice -n 10 magick - -strip -thumbnail "360x360>" -quality 78 "$2"',
            "sh", entry, target];
        precacheProc.running = true;
    }

    function close() { ShellState.launcherMode = ""; }

    function activate(index) {
        const item = results[index];
        if (item === undefined) return;
        if (item.calc) Quickshell.execDetached(["wl-copy", item.calc.copy]);
        else if (item.shell) Quickshell.execDetached([Quickshell.shellDir + "/scripts/launch.sh", "--", "sh", "-c", item.shell]);
        else if (mode === "apps") {
            const launch = Quickshell.shellDir + "/scripts/launch.sh";
            if (item.file) Quickshell.execDetached([launch, "--", "xdg-open", item.file]);
            else {
                recordLaunch(item.app.id);
                // Field codes (%U, %f...) stand for files we never pass; the script handles
                // Terminal=true, Path= and the shell's own environment.
                const cmd = item.app.command.filter(a => !/^%[a-zA-Z]$/.test(a)).map(a => a.replace(/%%/g, "%"));
                if (!cmd.length) item.app.execute();
                else Quickshell.execDetached([launch].concat(item.app.runInTerminal ? ["--terminal"] : [],
                    item.app.workingDirectory ? ["--cwd", item.app.workingDirectory] : [], ["--"], cmd));
            }
        } else if (mode === "clipboard")
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", item]);
        else Quickshell.execDetached(["wl-copy", item.split(" ")[0]]);
        close();
    }

    function removeClip(all) {
        if (all) {
            Quickshell.execDetached(["sh", "-c", "cliphist wipe; rm -rf \"$HOME/.cache/rei/clip\""]);
            clips = [];
        } else if (currentClip) {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete; rm -f \"$2\"", "sh", currentClip, home + "/.cache/rei/clip/" + Qt.md5(currentClip) + ".jpg"]);
            clips = clips.filter(c => c !== currentClip);
        }
    }

    implicitWidth: mode === "clipboard" ? 800 : mode === "emoji" ? 580 : 640
    implicitHeight: mode === "clipboard" ? 500 : mode === "emoji" ? 380 : 470
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: !ShellState.takingScreenshot
        windows: [win]
        onCleared: if (!ShellState.takingScreenshot) win.close()
    }

    Process {
        running: win.mode === "clipboard"
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                win.clips = text.split("\n").filter(Boolean);
                win.precacheQueue = win.clips.filter(c => /\[\[ binary data .* (png|jpe?g|webp|gif|bmp) \d+x\d+ \]\]$/.test(c)).slice(0, 5);
                win.nextPrecache();
            }
        }
    }
    Process {
        id: precacheProc
        onExited: win.nextPrecache()
    }
    Process {
        id: thumbProc
        property string target
        onExited: code => {
            if (target !== win.clipTarget && win.clipThumb === "") win.makeThumb();
            else if (target === win.clipTarget && code === 0) win.clipThumb = "file://" + target + "?1";
        }
    }
    Process {
        id: textProc
        property string clip
        stdout: StdioCollector { onStreamFinished: if (textProc.clip === win.currentClip && text) win.clipText = text }
        onExited: if (clip !== win.currentClip) win.loadText()
    }
    FileView {
        id: launchFile
        path: win.mode === "apps" ? win.home + "/.local/share/rei/launch-counts.json" : ""
        printErrors: false
        onLoaded: { try { win.launchCounts = JSON.parse(text()); } catch (e) { win.launchCounts = {}; } }
    }
    FileView {
        path: win.mode === "emoji" ? Quickshell.shellDir + "/launcher/emoji.txt" : ""
        onLoaded: win.emojis = text().split("\n").filter(Boolean).map(line => ({ line, lower: line.toLowerCase() }))
    }

    // Files: fd by name under $HOME (skips hidden and git-ignored), after typing settles.
    Timer {
        id: fileDelay
        interval: 250
        onTriggered: {
            fileProc.running = false;
            if (win.query.length < 2) return;
            fileProc.q = win.query;
            fileProc.command = ["fd", "--ignore-case", "--fixed-strings", "--max-depth", "6", "--max-results", "40", "--", win.query, win.home];
            fileProc.running = true;
        }
    }
    Process {
        id: fileProc
        property string q
        stdout: StdioCollector {
            onStreamFinished: {
                if (fileProc.q !== win.query) return; // a newer query is on its way
                const q = fileProc.q;
                // Names that start with the query first, then the shallowest paths.
                win.files = text.split("\n").filter(Boolean).map(p => ({ p, s: (win.baseName(p).toLowerCase().startsWith(q) ? 0 : 100) + p.split("/").length }))
                    .sort((a, b) => a.s - b.s).slice(0, 8).map(r => r.p);
            }
        }
    }

    component Key: RowLayout {
        property string k
        property string t
        spacing: 6
        Rectangle {
            implicitWidth: Math.max(20, keyText.implicitWidth + 10)
            implicitHeight: 18
            radius: 4
            color: "transparent"
            border.width: 1
            border.color: Theme.outlineVariant
            BarText { id: keyText; anchors.centerIn: parent; text: parent.parent.k; font.pixelSize: 10; color: Theme.fgVariant }
        }
        BarText { text: parent.t; font.pixelSize: 11; color: Theme.fgVariant }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            SearchField {
                id: search
                readonly property bool isShellQuery: win.mode === "apps" && text.trim().startsWith(">")
                Layout.fillWidth: true
                implicitHeight: 58
                color: "transparent"
                textSize: 18
                symbol: isShellQuery ? "terminal-2" : ""
                iconColor: isShellQuery ? Theme.primary : Theme.outline
                badge: isShellQuery ? "SHELL" : ""
                placeholder: win.mode === "apps" ? "Search apps, files, or > command" : win.mode === "clipboard" ? "Search clipboard" : "Search emoji"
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
                    else if (win.mode === "clipboard" && event.key === Qt.Key_Delete) win.removeClip(event.modifiers & Qt.ShiftModifier);
                    else return;
                    event.accepted = true;
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.outlineVariant }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: win.mode === "apps" ? appsView : win.mode === "clipboard" ? clipView : emojiView
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.outlineVariant }
            // Footer: what the keys do, and the mode's own status on the right.
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 10
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                spacing: 16

                // Emoji: the selected one and its name.
                BarText {
                    visible: win.mode === "emoji" && win.results.length > 0
                    text: win.mode === "emoji" ? (win.results[win.current] ?? "").split(" ")[0] : ""
                    font.pixelSize: 16
                }
                BarText {
                    visible: win.mode === "emoji" && win.results.length > 0
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    text: {
                        const e = win.mode === "emoji" ? win.results[win.current] ?? "" : "";
                        return e.slice(e.indexOf(" ") + 1);
                    }
                }
                Key { visible: win.mode !== "emoji" && win.results.length > 0; k: "↵"; t: win.mode === "clipboard" ? "Copy" : win.results[win.current]?.shell ? "Run" : win.results[win.current]?.file ? "Open file" : "Open" }
                Key { visible: win.mode === "apps" && win.results.length > 0; k: "↑↓"; t: "Move" }
                Key { visible: win.mode === "clipboard" && win.results.length > 0; k: "Del"; t: "Remove" }
                Key { visible: win.mode === "clipboard" && win.clips.length > 0; k: "Shift Del"; t: "Clear all" }
                BarText {
                    visible: win.results.length === 0
                    text: win.mode === "clipboard" && win.clips.length === 0 ? "Clipboard history is empty" : "No results"
                    font.pixelSize: 11
                    color: Theme.fgVariant
                }
                Item { visible: win.mode !== "emoji" || win.results.length === 0; Layout.fillWidth: true }
                BarText {
                    visible: win.mode === "clipboard" && win.results.length > 0
                    text: win.results.length + " entries"
                    font.pixelSize: 11
                    color: Theme.fgVariant
                }
                Key { visible: win.mode === "emoji" && win.results.length > 0; k: "↵"; t: "Copy" }
                Key { k: "Esc"; t: "Close" }
            }
        }
    }

    // --- Apps and files: one list; a "Files" label above the first file ---
    Component {
        id: appsView
        ListView {
            clip: true
            topMargin: 8
            bottomMargin: 8
            leftMargin: 8
            rightMargin: 8
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: win.results
            currentIndex: win.current

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool isFile: modelData.file !== undefined
                readonly property bool isCalc: modelData.calc !== undefined
                readonly property bool isShell: modelData.shell !== undefined
                readonly property bool labelled: index === win.firstFile
                readonly property bool current: index === win.current
                width: ListView.view.width - 16
                height: (isCalc ? 64 : 48) + (labelled ? 26 : 0)

                BarText {
                    visible: row.labelled
                    x: 10
                    y: 8
                    text: "Files"
                    font.pixelSize: 11
                    color: Theme.outline
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: row.isCalc ? 64 : 48
                    radius: Theme.rSmall
                    color: row.current ? Theme.surface : row.isCalc ? Theme.layer1 : "transparent"

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                        spacing: 12
                        Symbol {
                            visible: row.isCalc || row.isShell
                            Layout.preferredWidth: 28
                            icon: row.isShell ? "terminal-2" : "calculator"
                            font.pixelSize: 24
                            color: Theme.primary
                        }
                        IconImage {
                            visible: !row.isCalc && !row.isShell
                            implicitSize: row.isFile ? 24 : 28
                            Layout.preferredWidth: 28
                            source: (row.isCalc || row.isShell) ? "" : row.isFile ? Quickshell.iconPath(win.fileIcon(row.modelData.file), "text-x-generic")
                                : row.modelData.app.icon.startsWith("/") ? "file://" + row.modelData.app.icon
                                : Quickshell.iconPath(row.modelData.app.icon, "application-x-executable")
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            BarText {
                                Layout.fillWidth: true
                                text: row.isCalc ? row.modelData.calc.text : row.isShell ? row.modelData.shell : row.isFile ? win.baseName(row.modelData.file) : row.modelData.app.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.pixelSize: row.isCalc ? 20 : 14
                                font.family: row.isShell ? Theme.mono : Theme.font
                                font.weight: (row.isCalc) ? Font.DemiBold : Font.Normal
                            }
                            BarText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: row.isCalc ? row.modelData.calc.detail + "  ·  Enter to copy"
                                    : row.isShell ? "Run shell command  ·  Enter to execute"
                                    : row.isFile ? win.folderOf(row.modelData.file) : row.modelData.app.genericName || row.modelData.app.comment
                                textFormat: Text.PlainText
                                elide: row.isFile ? Text.ElideMiddle : Text.ElideRight
                                font.pixelSize: 11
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
    }

    // --- Clipboard: entries left, a large preview right ---
    Component {
        id: clipView
        RowLayout {
            spacing: 0
            ListView {
                Layout.preferredWidth: 400
                Layout.fillHeight: true
                clip: true
                topMargin: 8
                bottomMargin: 8
                leftMargin: 8
                rightMargin: 8
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                model: win.results
                currentIndex: win.current

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool image: /\[\[ binary data /.test(modelData)
                    width: ListView.view.width - 16
                    height: 36
                    radius: Theme.rSmall
                    color: index === win.current ? Theme.surface : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 10
                        Symbol { icon: row.image ? "photo" : "clipboard"; font.pixelSize: 15; color: Theme.fgVariant }
                        BarText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            font.pixelSize: 13
                            text: row.image ? "Image" : row.modelData.slice(row.modelData.indexOf("\t") + 1).replace(/\s+/g, " ")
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
            Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Theme.outlineVariant }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 16
                spacing: 12
                visible: win.currentClip !== ""

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.rSmall
                    color: Theme.layer1

                    Image {
                        visible: win.clipIsImage
                        anchors.fill: parent
                        anchors.margins: 8
                        source: win.clipThumb
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: false
                        sourceSize.width: 340
                        onStatusChanged: if (status === Image.Error && win.clipTarget && !win.clipFailed) {
                            win.clipFailed = true;
                            win.clipThumb = "";
                            win.makeThumb();
                        }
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
                        anchors.margins: 12
                        text: win.clipText
                        textFormat: Text.PlainText
                        verticalAlignment: Text.AlignTop
                        wrapMode: Text.WrapAnywhere
                        elide: Text.ElideRight
                        font.family: Theme.mono
                        font.pixelSize: 12
                    }
                }
                GridLayout {
                    columns: 2
                    columnSpacing: 16
                    rowSpacing: 4
                    BarText { text: "Type"; font.pixelSize: 12; color: Theme.fgVariant }
                    BarText { text: win.clipIsImage ? win.clipImage[2].toUpperCase() + " image" : "Text"; font.pixelSize: 12 }
                    BarText { text: "Size"; font.pixelSize: 12; color: Theme.fgVariant }
                    BarText {
                        font.pixelSize: 12
                        text: {
                            if (win.clipIsImage) return win.clipImage[3].replace("x", " × ") + "  ·  " + win.clipImage[1];
                            const t = win.clipText.replace(/\n+$/, ""), n = t.split("\n").length;
                            return t.length + " characters  ·  " + n + (n > 1 ? " lines" : " line");
                        }
                    }
                }
            }
        }
    }

    // --- Emoji: grid; the footer names the selected one ---
    Component {
        id: emojiView
        GridView {
            id: grid
            clip: true
            topMargin: 10
            leftMargin: 10
            rightMargin: 10
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            cellWidth: Math.floor((width - 20) / win.emojiColumns)
            cellHeight: 48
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
                    anchors.margins: 2
                    radius: Theme.rSmall
                    color: cell.index === win.current ? Theme.surface : hit.containsMouse ? Theme.layer1 : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: cell.modelData.split(" ")[0]
                    font.pixelSize: 24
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
    }
}
