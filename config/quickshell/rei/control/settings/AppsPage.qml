import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar
import qs.control
import qs.services

// Apps & Terminal: default apps behind the keybinds (`local X = "..."` in keybinds.lua).
Page {
    id: page
    title: "Apps & Terminal"
    readonly property var roles: [
        { key: "terminal", label: "Terminal", bind: "Super + Return", choices: ["kitty", "foot", "alacritty", "ghostty", "wezterm"] },
        { key: "fileManager", label: "File manager", bind: "Super + E", choices: ["nemo", "nautilus", "thunar", "dolphin"] },
        { key: "tuiFileManager", label: "Terminal file manager", bind: "Super + Shift + E", choices: ["yazi", "ranger", "lf", "nnn"] },
        { key: "browser", label: "Browser", bind: "Super + W", choices: ["zen-browser", "firefox", "chromium", "brave", "google-chrome-stable"] }
    ]
    property var installed: []
    property var current: ({})

    Process {
        running: true
        command: ["sh", "-c", 'for b in "$@"; do command -v "$b" >/dev/null && echo "$b"; done', "sh",
            ...[].concat(...page.roles.map(r => r.choices))]
        stdout: StdioCollector { onStreamFinished: page.installed = text.split("\n").filter(Boolean) }
    }
    FileView {
        path: HyprConfig.dir + "keybinds.lua"
        onLoaded: {
            const c = {};
            for (const r of page.roles) c[r.key] = HyprConfig.read(text(), "local " + r.key) ?? "";
            page.current = c;
        }
    }

    Repeater {
        model: page.roles
        ColumnLayout {
            id: role
            required property var modelData
            readonly property var choices: modelData.choices.filter(c => page.installed.includes(c) || c === page.current[modelData.key])
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                SectionLabel { text: role.modelData.label }
                BarText {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: role.modelData.bind
                    color: Theme.outline
                    font.pixelSize: 11
                }
                Rectangle {
                    implicitWidth: 76
                    implicitHeight: 28
                    radius: 14
                    color: launch.containsMouse ? Theme.surfaceAlt : Theme.surface
                    BarText { anchors.centerIn: parent; text: "Launch"; font.pixelSize: 11 }
                    MouseArea {
                        id: launch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const app = page.current[role.modelData.key];
                            const cmd = role.modelData.key === "tuiFileManager" ? page.current.terminal + " -e " + app : app;
                            Quickshell.execDetached(["sh", "-c", cmd]);
                            ShellState.settingsOpen = false;
                        }
                    }
                }
            }
            Segmented {
                Layout.fillWidth: true
                visible: role.choices.length > 0
                current: page.current[role.modelData.key]
                options: role.choices.map(c => ({ value: c, label: c }))
                onSelected: v => {
                    page.current = Object.assign({}, page.current, { [role.modelData.key]: v });
                    HyprConfig.saveThen("keybinds.lua", "local " + role.modelData.key, v, "hyprctl reload >/dev/null");
                }
            }
            BarText {
                visible: role.choices.length === 0
                text: "None installed (" + role.modelData.choices.join(", ") + ")"
                color: Theme.outline
            }
        }
    }
}
