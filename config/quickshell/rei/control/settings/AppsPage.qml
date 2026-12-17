import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.bar
import qs.control
import qs.services

// Apps & Terminal: default apps behind the keybinds. Choices are the installed apps of each kind
// (desktop entry categories). A choice is saved per user in ~/.config/rei/apps.lua (overriding
// the defaults in hypr/keybinds.lua) and set as the system default where one exists
// (scripts/apps-set.sh).
Page {
    id: page
    title: "Apps & Terminal"

    readonly property var roles: [
        { key: "terminal", label: "Terminal", bind: "Super + Return",
          match: e => e.categories.includes("TerminalEmulator") },
        { key: "fileManager", label: "File manager", bind: "Super + E",
          match: e => e.categories.includes("FileManager") && !e.runInTerminal },
        { key: "tuiFileManager", label: "Terminal file manager", bind: "Super + Shift + E",
          match: e => e.categories.includes("FileManager") && e.runInTerminal },
        { key: "browser", label: "Browser", bind: "Super + W",
          match: e => e.categories.includes("WebBrowser") },
        { key: "codeEditor", label: "Code editor", bind: "Super + C",
          match: e => e.categories.includes("IDE") || (e.categories.includes("Development") && e.categories.includes("TextEditor")) },
        { key: "textEditor", label: "Text editor", bind: "Super + X",
          match: e => e.categories.includes("TextEditor") && !e.categories.includes("IDE") },
        { key: "volumeMixer", label: "Volume mixer", bind: "Ctrl + Super + V",
          match: e => e.categories.includes("Mixer") },
        { key: "taskManager", label: "Task manager", bind: "Ctrl + Shift + Escape",
          match: e => e.categories.includes("Monitor") && e.categories.includes("System") }
    ]
    property var defaults: ({})  // from keybinds.lua
    property var overrides: ({}) // from ~/.config/rei/apps.lua
    readonly property var current: Object.assign({}, defaults, overrides)

    function parse(text) {
        const out = {};
        const re = /^\s+(\w+) = "([^"]*)"/gm;
        for (let m = re.exec(text); m; m = re.exec(text)) out[m[1]] = m[2];
        return out;
    }
    // Launch command for an entry: its Exec without field codes; terminal apps run in the terminal
    // (except the terminal file manager, which keybinds.lua wraps itself).
    function commandFor(e, role, terminal) {
        const args = e.command.filter(a => !a.startsWith("%"));
        if (!args.length) return "";
        // Bare name when the Exec path is a system bin (matches keybinds.lua); other paths stay
        // whole, as they may not be on PATH (e.g. ~/.local installs).
        if (/^\/usr\/(local\/)?bin\//.test(args[0])) args[0] = args[0].split("/").pop();
        let cmd = args.join(" ");
        if (e.runInTerminal && role !== "tuiFileManager") cmd = terminal + " -e " + cmd;
        // apps-set.sh accepts plain commands only; anything else starts through the desktop entry.
        return /^[A-Za-z0-9 ._+\/-]+$/.test(cmd) ? cmd : "gtk-launch " + e.id.replace(/\.desktop$/, "");
    }

    // Saving: errors show on the page and the choice reverts to what the file holds.
    property string error: ""
    Process {
        id: saver
        stderr: StdioCollector { onStreamFinished: page.error = text.trim() }
        onExited: code => { if (code !== 0) { page.overrides = page.parse(userFile.text()); } }
    }
    function choose(role, cmd, id) {
        page.error = "";
        page.overrides = Object.assign({}, page.overrides, { [role]: cmd });
        saver.command = [Quickshell.shellDir + "/scripts/apps-set.sh", role, cmd, id.replace(/\.desktop$/, "") + ".desktop"];
        saver.running = true;
    }

    BarText {
        visible: page.error !== ""
        Layout.fillWidth: true
        text: "Couldn't save: " + page.error
        color: Theme.error
        wrapMode: Text.Wrap
    }

    FileView {
        path: HyprConfig.dir + "keybinds.lua"
        onLoaded: page.defaults = page.parse(text().split("local okApps")[0])
    }
    FileView {
        id: userFile
        path: Quickshell.env("HOME") + "/.config/rei/apps.lua"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: page.overrides = page.parse(text())
    }

    Repeater {
        model: page.roles
        Card {
            id: role
            required property var modelData
            readonly property string chosen: page.current[modelData.key] ?? ""
            readonly property string defCmd: page.defaults[modelData.key] ?? ""
            readonly property string term: page.current.terminal ?? "kitty"
            readonly property var entries: {
                void DesktopEntries.applications.values; // re-run once entries load
                const seen = new Set();
                return DesktopEntries.applications.values
                    .filter(e => !e.noDisplay)
                    .map(e => ({ e, cmd: page.commandFor(e, role.modelData.key, role.term) }))
                    // Also the chosen and the default app: some (nemo, antigravity) lack the category.
                    .filter(x => x.cmd && (role.modelData.match(x.e) || x.cmd === role.chosen || x.cmd === role.defCmd))
                    .filter(x => !seen.has(x.cmd) && seen.add(x.cmd))
                    .sort((a, b) => a.e.name.localeCompare(b.e.name));
            }
            // Same names (nemo and Nautilus are both "Files"): add the command.
            function label(x) {
                return entries.filter(o => o.e.name === x.e.name).length > 1 ? x.e.name + " · " + x.cmd.split(" ")[0].split("/").pop() : x.e.name;
            }
            // The chosen command when no installed entry has it (set by hand, or the app has no entry).
            readonly property bool custom: chosen !== "" && !entries.some(x => x.cmd === chosen)
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                BarText { text: role.modelData.label; font.weight: Font.DemiBold }
                BarText {
                    Layout.fillWidth: true
                    text: role.modelData.bind
                    color: Theme.outline
                    font.pixelSize: 11
                }
                BarText {
                    text: role.chosen
                    color: Theme.fgVariant
                    font.pixelSize: 11
                    elide: Text.ElideMiddle
                    Layout.maximumWidth: 220
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: role.entries
                    Rectangle {
                        id: chip
                        required property var modelData
                        readonly property bool selected: modelData.cmd === role.chosen
                        implicitWidth: chipRow.implicitWidth + 24
                        implicitHeight: 38
                        radius: Theme.rSmall
                        color: selected ? Theme.primaryContainer : hit.containsMouse ? Theme.surfaceAlt : Theme.surface
                        border.width: selected ? 1 : 0
                        border.color: Theme.primary
                        RowLayout {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 8
                            IconImage {
                                implicitSize: 20
                                source: chip.modelData.e.icon.startsWith("/") ? "file://" + chip.modelData.e.icon
                                    : Quickshell.iconPath(chip.modelData.e.icon, "application-x-executable")
                            }
                            BarText {
                                text: role.label(chip.modelData)
                                color: chip.selected ? Theme.fgOnPrimaryContainer : Theme.fg
                            }
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.choose(role.modelData.key, chip.modelData.cmd, chip.modelData.e.id)
                        }
                    }
                }
                Rectangle {
                    visible: role.custom
                    implicitWidth: customText.implicitWidth + 24
                    implicitHeight: 38
                    radius: Theme.rSmall
                    color: Theme.primaryContainer
                    border.width: 1
                    border.color: Theme.primary
                    BarText {
                        id: customText
                        anchors.centerIn: parent
                        text: role.chosen + "  (no app entry)"
                        color: Theme.fgOnPrimaryContainer
                    }
                }
            }
            BarText {
                visible: role.entries.length === 0 && !role.custom
                text: "No installed app of this kind."
                color: Theme.outline
            }
        }
    }
}
