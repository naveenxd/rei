import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar
import qs.control.settings

// Loaded only while ShellState.settingsOpen (see shell.qml). Only the visible section exists.
PanelWindow {
    id: win
    readonly property int tab: ShellState.settingsTab
    readonly property var tabs: [
        { glyph: 0xf02dc, label: "Home" },              // md-home
        { glyph: 0xf03d8, label: "Appearance" },        // md-palette
        { glyph: 0xf0379, label: "Displays & Input" },  // md-monitor
        { glyph: 0xf057e, label: "Sound & Power" },     // md-volume_high
        { glyph: 0xf003b, label: "Apps & Terminal" },   // md-apps
        { glyph: 0xf030c, label: "Keybindings" },       // md-keyboard
        { glyph: 0xf051b, label: "Screen Time" },       // md-timer_sand
        { glyph: 0xf062e, label: "Features" },          // md-tune
        { glyph: 0xf02fd, label: "About" }              // md-information_outline
    ]

    implicitWidth: Math.min(1024, screen?.width ?? 1024)
    implicitHeight: Math.min(700, screen?.height ?? 700)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: true
        windows: [win]
        onCleared: ShellState.settingsOpen = false
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 12
        Elevation { corner: Theme.rLarge; spread: 10 }
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.hairline
        focus: true
        Keys.onEscapePressed: ShellState.settingsOpen = false

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 18

            // Sidebar on its own darker layer.
            Rectangle {
                Layout.preferredWidth: 220
                Layout.fillWidth: false
                Layout.fillHeight: true
                radius: Theme.rLarge - 6
                color: Theme.layer1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    // Profile: click the picture to change it, the name to edit it.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 14
                        Layout.topMargin: 4
                        Layout.leftMargin: 4
                        spacing: 10
                        Avatar {
                            size: 46
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.pickAvatar(win.tab)
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            TextInput {
                                id: nameInput
                                Layout.fillWidth: true
                                text: Prefs.displayName || Quickshell.env("USER")
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 16
                                font.bold: true
                                maximumLength: 40
                                clip: true
                                selectByMouse: true
                                // Empty, or the login name, means "use the login name".
                                onEditingFinished: {
                                    const n = text.trim();
                                    Prefs.displayName = n === Quickshell.env("USER") ? "" : n;
                                    focus = false;
                                }
                                Keys.onEscapePressed: { text = Prefs.displayName || Quickshell.env("USER"); focus = false; }
                                Rectangle { // underline while editing
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: -2 }
                                    height: 1
                                    color: Theme.primary
                                    visible: nameInput.activeFocus
                                }
                            }
                            BarText {
                                Layout.fillWidth: true
                                text: ShellState.avatarError || "Settings"
                                color: ShellState.avatarError ? Theme.error : Theme.fgVariant
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Repeater {
                        model: win.tabs
                        Rectangle {
                            id: tabBtn
                            required property var modelData
                            required property int index
                            readonly property bool current: win.tab === index || win.tab === 9 && index === 0 // Updates opens from Home
                            Layout.fillWidth: true
                            implicitHeight: 42
                            radius: 21
                            color: current ? Theme.primaryContainer : tabHover.hovered ? Theme.surface : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.anim } }
                            HoverHandler { id: tabHover }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                spacing: 12
                                BarText {
                                    text: String.fromCodePoint(tabBtn.modelData.glyph)
                                    font.pixelSize: 17
                                    color: tabBtn.current ? Theme.fgOnPrimaryContainer : Theme.fgVariant
                                }
                                BarText {
                                    Layout.fillWidth: true
                                    text: tabBtn.modelData.label
                                    font.weight: tabBtn.current ? Font.DemiBold : Font.Normal
                                    color: tabBtn.current ? Theme.fgOnPrimaryContainer : Theme.fg
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.settingsTab = tabBtn.index
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    BarText {
                        Layout.leftMargin: 8
                        Layout.bottomMargin: 4
                        text: "Esc to close"
                        color: Theme.outline
                        font.pixelSize: 11
                    }
                }
            }

            Loader {
                id: pageLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 10
                Layout.bottomMargin: 6
                Layout.rightMargin: 10
                onLoaded: reveal.restart()
                NumberAnimation {
                    id: reveal
                    target: pageLoader
                    property: "opacity"
                    from: 0.35
                    to: 1
                    duration: Theme.settle
                    easing.type: Easing.OutCubic
                }
                sourceComponent: [home, appearance, displays, sound, apps, keybinds, wellbeing, features, about, updates][win.tab]
            }
        }
    }

    Component { id: home; HomePage {} }
    Component { id: appearance; AppearancePage {} }
    Component { id: displays; DisplaysPage {} }
    Component { id: sound; SoundPowerPage {} }
    Component { id: apps; AppsPage {} }
    Component { id: features; FeaturesPage {} }
    Component { id: about; AboutPage {} }
    Component { id: updates; UpdatesPage {} }
    Component { id: keybinds; KeybindsTab {} }
    Component { id: wellbeing; WellbeingPage {} }
}
