import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.bar

// Wallpaper grid. scripts/thumbs.sh pre-renders 400x225 JPEGs once (out of process), so the
// shell never decodes full-size wallpapers; GridView only creates visible cells.
ColumnLayout {
    id: tab
    readonly property string dir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/rei/thumbs/"
    property var files: []
    property bool loading: true
    property string current: ""
    readonly property var shown: search.text ? files.filter(f => f.toLowerCase().includes(search.text.toLowerCase())) : files

    spacing: 12

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/thumbs.sh", tab.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                tab.files = text.split("\n").filter(Boolean);
                tab.loading = false;
            }
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/rei/current_wallpaper"
        printErrors: false
        onLoaded: tab.current = text().trim()
    }

    RowLayout {
        Layout.fillWidth: true
        SearchField { id: search; Layout.fillWidth: true; placeholder: "Filter wallpapers" }
        BarText {
            text: tab.loading ? "Generating thumbnails…" : tab.shown.length + " images"
            color: Theme.outline
            Layout.leftMargin: 8
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            cellWidth: Math.floor(width / 4)
            cellHeight: Math.round(cellWidth * 9 / 16)
            boundsBehavior: Flickable.StopAtBounds
            model: tab.shown

            delegate: Item {
                required property string modelData
                width: grid.cellWidth
                height: grid.cellHeight

                // Plain Image: clipping shapes need shaders, which the software renderer skips.
                Image {
                    anchors.fill: parent
                    anchors.margins: 4
                    source: "file://" + tab.thumbDir + Qt.md5(modelData) + ".jpg"
                    sourceSize: Qt.size(width, height)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: modelData === tab.current
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.primary
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        tab.current = parent.modelData;
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/matugen/wallpaper.sh", parent.modelData]);
                    }
                }
            }
        }

        // Loading / empty state, centered where the grid would be.
        ColumnLayout {
            anchors.centerIn: parent
            visible: tab.loading || tab.files.length === 0
            spacing: 8
            BarText {
                Layout.alignment: Qt.AlignHCenter
                text: tab.loading ? "Generating thumbnails…" : "No wallpapers found in " + tab.dir
                font.pixelSize: 14
                font.bold: true
            }
            BarText {
                Layout.alignment: Qt.AlignHCenter
                visible: !tab.loading
                text: "Add .jpg / .png / .webp images there, or link an existing folder:\nln -s /path/to/wallpapers ~/Pictures/Wallpapers"
                horizontalAlignment: Text.AlignHCenter
                color: Theme.outline
            }
        }
    }
}
