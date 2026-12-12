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
    property int tab: ShellState.settingsTab
    readonly property var tabs: [
        { glyph: 0xf03d8, label: "Appearance" },        // md-palette
        { glyph: 0xf0379, label: "Displays & Input" },  // md-monitor
        { glyph: 0xf057e, label: "Sound & Power" },     // md-volume_high
        { glyph: 0xf003b, label: "Apps & Terminal" },   // md-apps
        { glyph: 0xf030c, label: "Keybindings" },       // md-keyboard
        { glyph: 0xf051b, label: "Wellbeing" },         // md-timer_sand
        { glyph: 0xf02fd, label: "About" }              // md-information_outline
    ]

    implicitWidth: 980
    implicitHeight: 640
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
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant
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

                    RowLayout {
                        Layout.bottomMargin: 14
                        Layout.topMargin: 6
                        Layout.leftMargin: 6
                        spacing: 10
                        BarText {
                            text: String.fromCodePoint(0xf0493) // md-cog
                            font.pixelSize: 20
                            color: Theme.primary
                        }
                        BarText {
                            text: "Settings"
                            font.pixelSize: 18
                            font.bold: true
                        }
                    }

                    Repeater {
                        model: win.tabs
                        Rectangle {
                            id: tabBtn
                            required property var modelData
                            required property int index
                            readonly property bool current: win.tab === index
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
                                    font.bold: tabBtn.current
                                    color: tabBtn.current ? Theme.fgOnPrimaryContainer : Theme.fg
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.tab = tabBtn.index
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
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 10
                Layout.bottomMargin: 6
                Layout.rightMargin: 10
                sourceComponent: [appearance, displays, sound, apps, keybinds, wellbeing, about][win.tab]
            }
        }
    }

    Component { id: appearance; AppearancePage {} }
    Component { id: displays; DisplaysPage {} }
    Component { id: sound; SoundPowerPage {} }
    Component { id: apps; AppsPage {} }
    Component { id: about; AboutPage {} }
    Component { id: keybinds; KeybindsTab {} }
    Component { id: wellbeing; WellbeingPage {} }
}
