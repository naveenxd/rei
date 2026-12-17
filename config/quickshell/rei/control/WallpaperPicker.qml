import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar
import qs.control.settings

// Wallpaper picker: one row per folder of ~/Pictures/Wallpapers, the current row large. Loaded only
// while ShellState.pickerOpen. Each row reuses up to nine slots around an animated position, so at most
// a few dozen small thumbnails exist however big the folders are, and nothing runs while it rests.
// Rows and images loop like a carousel when there are enough not to show one twice.
PanelWindow {
    id: win

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: home + "/Pictures/Wallpapers"
    readonly property string thumbDir: home + "/.cache/rei/thumbs/"

    // [{ path, relLower, folder }], pre-parsed once when listed so filtering doesn't re-split paths.
    property var files: []
    property var made: ({})   // thumbnails written while open: their images reload
    property bool listed: false
    property int unreadable: 0
    property string current: ""
    property string mode: "dark"
    property var cursor: ({}) // folder -> position; counts past the ends in folders that loop
    property int folder: 0 // counts past the ends when the folders loop
    property bool animate: false // off until the list is placed, so opening does not slide in
    readonly property int slots: 9
    readonly property int loopFrom: 5 // images per folder; fewer would show one twice
    readonly property bool loopFolders: rows.length >= 3

    // [{ name, files }], folder by folder; the filter matches the path below the wallpaper dir.
    readonly property var rows: {
        const q = search.text.toLowerCase(), by = {};
        for (const f of files) {
            if (q && !f.relLower.includes(q)) continue;
            (by[f.folder] = by[f.folder] ?? []).push(f.path);
        }
        return Object.keys(by).sort().map(name => ({ name, files: by[name] }));
    }
    readonly property int row: loopFolders ? mod(folder, rows.length) : Math.max(0, Math.min(folder, rows.length - 1))
    readonly property string selected: rows.length ? rows[row].files[indexIn(row)] : ""

    function mod(i, n) { return (i % n + n) % n; }
    function place(r, pos) { const n = rows[r].files.length; return n >= loopFrom ? pos : mod(pos, n); }
    // A folder small enough to be seen whole opens on its middle image, the others on the first.
    function posIn(r) { const n = rows[r].files.length; return place(r, cursor[rows[r].name] ?? (n < slots ? Math.floor((n - 1) / 2) : 0)); }
    function indexIn(r) { return mod(posIn(r), rows[r].files.length); }
    function select(r, pos) {
        const next = Object.assign({}, cursor);
        next[rows[r].name] = place(r, pos);
        cursor = next;
        const n = rows.length, half = Math.floor(n / 2); // looping: go the short way round
        folder = loopFolders ? folder + mod(r - row + half, n) - half : r;
    }
    function step(d) { if (rows.length) select(row, posIn(row) + d); }
    function stepFolder(d) { folder = loopFolders ? folder + d : Math.max(0, Math.min(row + d, rows.length - 1)); }
    function apply(path) {
        if (!path) return;
        current = path;
        Quickshell.execDetached([home + "/.config/matugen/wallpaper.sh", path]);
    }
    function random() {
        if (!rows.length) return;
        const r = Math.floor(Math.random() * rows.length), i = Math.floor(Math.random() * rows[r].files.length);
        select(r, i);
        apply(rows[r].files[i]);
    }
    // Open on the current wallpaper.
    function seek() {
        rows.forEach((r, n) => { const i = r.files.indexOf(current); if (i >= 0) select(n, i); });
        Qt.callLater(() => win.animate = true);
    }

    implicitWidth: 980
    implicitHeight: 640
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rei-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        active: !ShellState.takingScreenshot
        windows: [win]
        onCleared: if (!ShellState.takingScreenshot) ShellState.pickerOpen = false
    }

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/thumbs.sh", win.dir]
        stdout: SplitParser {
            property var found: []
            onRead: line => {
                if (win.listed) {
                    const next = Object.assign({}, win.made);
                    next[line] = true;
                    win.made = next;
                } else if (line.startsWith("-- ")) {
                    win.unreadable = Number(line.slice(3));
                    win.files = found.map(path => {
                        const rel = path.slice(win.dir.length + 1);
                        return {
                            path,
                            relLower: rel.toLowerCase(),
                            folder: rel.includes("/") ? rel.slice(0, rel.lastIndexOf("/")) : ""
                        };
                    });
                    win.listed = true;
                    win.seek();
                } else {
                    found.push(line);
                }
            }
        }
    }
    FileView {
        path: win.home + "/.cache/rei/current_wallpaper"
        printErrors: false
        onLoaded: { win.current = text().trim(); win.seek(); }
    }
    FileView {
        path: win.home + "/.cache/rei/mode"
        printErrors: false
        onLoaded: win.mode = text().trim() || "dark"
    }

    component Thumb: Rectangle {
        id: thumb
        property string path
        property bool focused: false
        signal picked()
        color: Theme.surface

        Image {
            anchors.fill: parent
            source: thumb.path ? "file://" + win.thumbDir + Qt.md5(thumb.path) + ".jpg" + (win.made[thumb.path] ? "?1" : "") : ""
            sourceSize: Qt.size(400, 225)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: thumb.focused ? 3 : thumb.path === win.current ? 2 : 0
            border.color: thumb.focused ? Theme.primary : Theme.tertiary
        }
        Rectangle {
            visible: thumb.focused && thumb.path === win.current
            anchors { left: parent.left; top: parent.top; margins: 10 }
            implicitWidth: currentText.implicitWidth + 18
            implicitHeight: 22
            radius: 11
            color: Theme.primary
            BarText { id: currentText; anchors.centerIn: parent; text: "Current"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.fgOnPrimary }
        }
        MouseArea {
            anchors.fill: parent
            enabled: thumb.path !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: thumb.picked()
        }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        signal clicked()
        implicitWidth: pillText.implicitWidth + 28
        implicitHeight: 36
        radius: 18
        color: Theme.surface
        BarText { id: pillText; anchors.centerIn: parent; text: pill.label; font.pixelSize: 11; font.weight: Font.DemiBold }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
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
                spacing: 12
                ReiArt { size: 24; color: Theme.primary }
                BarText { text: "Wallpapers"; font.pixelSize: 17; font.weight: Font.DemiBold }
                BarText {
                    Layout.fillWidth: true
                    text: win.listed ? win.rows.reduce((n, r) => n + r.files.length, 0) + " images" + (win.unreadable ? "  ·  " + win.unreadable + " not readable by you" : "") : ""
                    font.pixelSize: 11
                    color: Theme.outline
                }
                Segmented {
                    Layout.preferredWidth: 170
                    current: win.mode
                    options: [{ value: "dark", label: "Dark" }, { value: "light", label: "Light" }]
                    onSelected: v => {
                        win.mode = v;
                        Quickshell.execDetached([win.home + "/.config/matugen/wallpaper.sh", "--mode", v]);
                    }
                }
                Pill { label: "Random"; onClicked: win.random() }
                SearchField {
                    id: search
                    Layout.preferredWidth: 220
                    placeholder: "Filter"
                    onTextChanged: win.folder = 0
                    onKeyPressed: event => {
                        const act = ({
                            [Qt.Key_Left]: () => win.step(-1),
                            [Qt.Key_Right]: () => win.step(1),
                            [Qt.Key_PageUp]: () => win.step(-6),
                            [Qt.Key_PageDown]: () => win.step(6),
                            [Qt.Key_Up]: () => win.stepFolder(-1),
                            [Qt.Key_Down]: () => win.stepFolder(1),
                            [Qt.Key_Return]: () => win.apply(win.selected),
                            [Qt.Key_Enter]: () => win.apply(win.selected),
                            [Qt.Key_Escape]: () => { ShellState.pickerOpen = false; }
                        })[event.key];
                        if (act) { event.accepted = true; act(); }
                    }
                }
            }

            // Folder rows, scrolled so the current one is in view.
            Item {
                id: area
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                MouseArea {
                    property real acc: 0
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    // Touchpads send many small deltas: one image per 120 units.
                    onWheel: wheel => {
                        acc += wheel.angleDelta.y + wheel.angleDelta.x;
                        const steps = Math.trunc(acc / 120);
                        if (!steps) return;
                        acc -= steps * 120;
                        win.step(-steps);
                    }
                }

                // The animated folder position; the current row is at it, the others sit above and below.
                property real vpos: win.loopFolders ? win.folder : win.row
                Behavior on vpos { enabled: win.animate; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                Repeater {
                    model: win.rows.length

                    Column {
                        id: strip
                        required property int index
                        readonly property var data_: win.rows[index] ?? { name: "", files: [] }
                        readonly property int n: win.rows.length
                        readonly property real off: win.loopFolders ? win.mod(index - area.vpos + n / 2, n) - n / 2 : index - area.vpos
                        readonly property real grow: Math.max(0, 1 - Math.abs(off)) // 1 = current
                        readonly property bool active: index === win.row
                        // Current row 257 high, others 87, 14 apart. Looping: current in the middle.
                        readonly property real currentTop: win.loopFolders ? (area.height - 257) / 2
                            : (area.height - (257 + (n - 1) * 101)) / 2 + area.vpos * 101
                        width: area.width
                        y: currentTop + (off < 0 ? off * 101 : off <= 1 ? off * 271 : 271 + (off - 1) * 101)
                        opacity: win.loopFolders ? Math.max(0, Math.min(1, (n / 2 - Math.abs(off)) * 2)) : 1 // fades where it wraps
                        spacing: 6

                        BarText {
                            height: 19
                            text: (strip.data_.name ? strip.data_.name.split("/").join("  /  ") : "Wallpapers") + "   " + strip.data_.files.length
                            font.weight: Font.DemiBold
                            color: strip.active ? Theme.fg : Theme.outline
                            textFormat: Text.PlainText
                        }
                        Item {
                            id: lane
                            readonly property int count: strip.data_.files.length
                            readonly property bool loops: count >= win.loopFrom
                            readonly property int shown: Math.min(win.slots, count)
                            // The animated position; slots lay themselves out around it.
                            property real pos: win.rows[strip.index] ? win.posIn(strip.index) : 0
                            Behavior on pos { enabled: win.animate; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                            width: parent.width
                            height: 62 + 170 * strip.grow
                            opacity: 0.45 + 0.55 * strip.grow
                            clip: true

                            Repeater {
                                model: Math.abs(strip.off) < 3.5 ? lane.shown : 0
                                Thumb {
                                    required property int index
                                    readonly property int base: Math.round(lane.pos) - Math.floor(lane.shown / 2)
                                    // Looping: the slot takes whichever image is in view. Otherwise slot = image.
                                    readonly property int at: lane.loops ? base + win.mod(index - base, lane.shown) : index
                                    readonly property real off: at - lane.pos
                                    // Value from a by-distance table, interpolated between slots.
                                    function by(t) { const d = Math.min(4, Math.abs(off)), i = Math.floor(d); return t[i] + (t[Math.min(4, i + 1)] - t[i]) * (d - i); }
                                    function mix(a, b) { return a + (b - a) * strip.grow; }

                                    path: strip.data_.files[win.mod(at, lane.count)] ?? ""
                                    focused: strip.active && Math.abs(off) < 0.5
                                    opacity: !lane.loops ? 1 : Math.max(0, Math.min(1, (lane.shown / 2 - Math.abs(off)) * 2))
                                    width: mix(110, by([400, 150, 100, 100, 100]))
                                    height: mix(62, by([225, 190, 160, 160, 160]))
                                    x: lane.width / 2 - width / 2 + Math.sign(off) * mix(120 * Math.abs(off), by([0, 285, 420, 530, 640]))
                                    y: (lane.height - height) / 2
                                    onPicked: focused ? win.apply(path) : win.select(strip.index, at)
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: win.listed && win.rows.length === 0
                    spacing: 8
                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: win.files.length ? "Nothing matches" : "No wallpapers in ~/Pictures/Wallpapers"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: win.files.length === 0
                        text: "Add .jpg / .png / .webp images, in folders if you like."
                        color: Theme.outline
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                BarText {
                    Layout.fillWidth: true
                    text: win.selected.split("/").pop() || ""
                    font.weight: Font.DemiBold
                    elide: Text.ElideMiddle
                    textFormat: Text.PlainText
                }
                BarText {
                    text: "← → image   ↑ ↓ folder   Enter apply   Esc close"
                    font.pixelSize: 11
                    color: Theme.outline
                }
            }
        }
    }
}
