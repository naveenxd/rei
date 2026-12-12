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
        { glyph: 0xf030c, label: "Keybindings" }        // md-keyboard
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
        radius: 24
        color: Theme.bg
        border.width: 1
        border.color: Theme.surfaceAlt
        focus: true
        Keys.onEscapePressed: ShellState.settingsOpen = false

        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            ColumnLayout {
                Layout.preferredWidth: 200
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 6

                BarText {
                    text: "Settings"
                    font.pixelSize: 18
                    font.bold: true
                    Layout.bottomMargin: 10
                    Layout.leftMargin: 8
                }

                Repeater {
                    model: win.tabs
                    Rectangle {
                        id: tabBtn
                        required property var modelData
                        required property int index
                        readonly property bool current: win.tab === index
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 20
                        color: current ? Theme.primary : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.anim } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            spacing: 10
                            BarText {
                                text: String.fromCodePoint(tabBtn.modelData.glyph)
                                font.pixelSize: 16
                                color: tabBtn.current ? Theme.fgOnPrimary : Theme.fg
                            }
                            BarText {
                                Layout.fillWidth: true
                                text: tabBtn.modelData.label
                                color: tabBtn.current ? Theme.fgOnPrimary : Theme.fg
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
                    text: "Esc to close"
                    color: Theme.outline
                    font.pixelSize: 11
                }
            }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: [appearance, displays, sound, apps, keybinds][win.tab]
            }
        }
    }

    Component { id: appearance; AppearancePage {} }
    Component { id: displays; DisplaysPage {} }
    Component { id: sound; SoundPowerPage {} }
    Component { id: apps; AppsPage {} }
    Component { id: keybinds; KeybindsTab {} }
}
