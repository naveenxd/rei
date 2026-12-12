import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar
import qs.control
import qs.services

// Super + / cheat sheet: searchable, categories flow in columns (inspired by end-4's cheatsheet).
PanelWindow {
    id: win
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var shown: Keybinds.binds.filter(b => !query || (b.keys + " " + b.cat + " " + b.desc).toLowerCase().includes(query))

    implicitWidth: Math.min(1280, (screen?.width ?? 1920) * 0.8)
    implicitHeight: Math.min(760, (screen?.height ?? 1080) * 0.78)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-keybinds"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: true
        windows: [win]
        onCleared: ShellState.keybindsOpen = false
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rLarge
        color: Theme.bg
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                BarText {
                    text: String.fromCodePoint(0xf030c) + "  Keybindings"
                    font.pixelSize: 18
                    font.bold: true
                }
                SearchField {
                    id: search
                    Layout.fillWidth: true
                    placeholder: "Search keybindings"
                    focus: true
                    onKeyPressed: event => { if (event.key === Qt.Key_Escape) ShellState.keybindsOpen = false; }
                }
                BarText {
                    text: "Edit in Settings"
                    color: Theme.primary
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { ShellState.keybindsOpen = false; ShellState.openSettings(4); }
                    }
                }
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: flow.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds

                // Wheel scrolls sideways through the columns.
                WheelHandler {
                    onWheel: event => flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width,
                        flick.contentX - event.angleDelta.y))
                }

                Flow {
                    id: flow
                    height: flick.height
                    flow: Flow.TopToBottom
                    spacing: 12

                    Repeater {
                        model: Keybinds.categories.filter(c => win.shown.some(b => b.cat === c))

                        Rectangle {
                            id: card
                            required property string modelData
                            width: 400
                            height: col.implicitHeight + 24
                            radius: Theme.rNormal
                            color: Theme.layer1

                            ColumnLayout {
                                id: col
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                                spacing: 6

                                BarText {
                                    text: card.modelData
                                    font.bold: true
                                    color: Theme.primary
                                    Layout.bottomMargin: 2
                                }
                                Repeater {
                                    model: win.shown.filter(b => b.cat === card.modelData)
                                    RowLayout {
                                        id: row
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 10
                                        KeyChips { keys: row.modelData.keys; Layout.preferredWidth: 190 }
                                        BarText {
                                            Layout.fillWidth: true
                                            text: row.modelData.desc
                                            wrapMode: Text.WordWrap
                                            color: Theme.fgVariant
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
