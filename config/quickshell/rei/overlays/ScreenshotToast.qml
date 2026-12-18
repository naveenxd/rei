import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.bar

// Bottom-right toast after scripts/screenshot.sh: thumbnail (made by thumbs.sh, never the full
// image), Copy, Annotate, Open folder, Dismiss. Closes after 5 s, paused while hovered.
PanelWindow {
    id: win
    required property string path
    readonly property string folder: path.replace(/\/[^/]*$/, "")
    readonly property string launch: Quickshell.shellDir + "/scripts/launch.sh"

    function close() { ShellState.screenshotPath = ""; }
    function run(cmd) { Quickshell.execDetached(cmd); close(); }

    anchors { bottom: true; right: true }
    margins { bottom: 12; right: 12 }
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-screenshot"
    implicitWidth: card.width
    implicitHeight: card.height
    color: "transparent"

    Timer {
        interval: 5000
        running: !hover.hovered
        onTriggered: win.close()
    }

    Rectangle {
        id: card
        width: 320
        height: col.implicitHeight + 24
        radius: Theme.rNormal
        color: Theme.bg
        border.width: 1
        border.color: Theme.surfaceAlt
        HoverHandler { id: hover }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width * 9 / 16
                radius: Theme.rSmall
                color: Theme.layer1
                Image {
                    anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME") + "/.cache/rei/thumbs/" + Qt.md5(win.path) + ".jpg"
                    sourceSize: Qt.size(400, 225)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.run([win.launch, "--", "xdg-open", win.path])
                }
            }

            BarText {
                Layout.fillWidth: true
                text: "Screenshot saved and copied"
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { icon: "copy", label: "Copy", cmd: ["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", win.path] },
                        { icon: "pencil", label: "Annotate", cmd: [win.launch, "--", "sh", "-c",
                            "if command -v satty >/dev/null; then exec satty --filename \"$1\" --output-filename \"$1\";"
                            + " elif command -v swappy >/dev/null; then exec swappy -f \"$1\" -o \"$1\"; else exec xdg-open \"$1\"; fi",
                            "sh", win.path] },
                        { icon: "folder", label: "Folder", cmd: [win.launch, "--", "xdg-open", win.folder] },
                        { icon: "trash", label: "", danger: true, cmd: ["rm", "-f", win.path] },
                        { icon: "x", label: "", cmd: null }
                    ]
                    Pill {
                        id: btn
                        required property var modelData
                        Layout.fillWidth: modelData.label !== ""
                        interactive: true
                        implicitHeight: 30
                        rowSpacing: 6
                        color: modelData.danger ? Qt.alpha(Theme.error, hovered ? 0.28 : 0.14) : (hovered ? Theme.surfaceAlt : Theme.surface)
                        onClicked: modelData.cmd ? win.run(modelData.cmd) : win.close()
                        Symbol { icon: btn.modelData.icon; font.pixelSize: 15; color: btn.modelData.danger ? Theme.error : Theme.fg }
                        BarText { visible: text !== ""; text: btn.modelData.label; font.pixelSize: 11 }
                    }
                }
            }
        }
    }
}
