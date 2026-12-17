import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.bar
import qs.overlays
import qs.services

// Keybindings: search, category filter, and rebinding (press the new combo, or type it).
ColumnLayout {
    id: tab
    property string category: "All"
    property int editing: -1 // line of the bind being edited
    property string combo: ""
    property string error: ""
    function normalizeCombo(s) {
        return s.split("+").map(p => p.trim().toUpperCase()).filter(Boolean).sort().join("+");
    }
    readonly property var conflict: {
        if (editing < 0 || !combo.trim()) return null;
        const norm = normalizeCombo(combo);
        return Keybinds.binds.find(b => b.line !== editing && normalizeCombo(b.keys) === norm) ?? null;
    }
    readonly property var shown: {
        const q = search.text.toLowerCase();
        return Keybinds.binds.filter(b => (category === "All" || b.cat === category)
            && (!q || (b.keys + " " + b.cat + " " + b.desc).toLowerCase().includes(q)));
    }

    // While recording, Hyprland sits in the empty `rei-record` submap so combos reach us.
    function startEdit(b) {
        editing = b.line;
        combo = "";
        error = "";
        Hyprland.dispatch('hl.dsp.submap("rei-record")');
    }
    function stopEdit() {
        if (editing < 0) return;
        editing = -1;
        Hyprland.dispatch('hl.dsp.submap("reset")');
    }
    function save() {
        if (!/^([A-Z]+ \+ )*[A-Za-z0-9_]+$/.test(combo)) { error = "Use e.g. SUPER + SHIFT + K"; return; }
        if (conflict) { error = "Conflicts with " + conflict.desc; return; }
        saver.command = [Quickshell.shellDir + "/scripts/keybind-set.sh", Keybinds.file, String(editing), combo];
        saver.running = true;
    }

    // Qt key event -> Hyprland combo ("SUPER + SHIFT + K"); "" while only modifiers are held.
    readonly property var names: ({
        [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Return", [Qt.Key_Space]: "Space", [Qt.Key_Tab]: "Tab",
        [Qt.Key_Backtab]: "Tab", [Qt.Key_Backspace]: "BackSpace", [Qt.Key_Delete]: "Delete", [Qt.Key_Insert]: "Insert",
        [Qt.Key_Print]: "Print", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_PageUp]: "Page_Up",
        [Qt.Key_PageDown]: "Page_Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Up]: "Up",
        [Qt.Key_Down]: "Down", [Qt.Key_Slash]: "Slash", [Qt.Key_Question]: "Slash", [Qt.Key_Period]: "Period",
        [Qt.Key_Greater]: "Period", [Qt.Key_Comma]: "Comma", [Qt.Key_Less]: "Comma", [Qt.Key_Minus]: "Minus",
        [Qt.Key_Underscore]: "Minus", [Qt.Key_Equal]: "Equal", [Qt.Key_Plus]: "Equal", [Qt.Key_Semicolon]: "semicolon",
        [Qt.Key_Colon]: "semicolon", [Qt.Key_Apostrophe]: "apostrophe", [Qt.Key_QuoteDbl]: "apostrophe",
        [Qt.Key_BracketLeft]: "bracketleft", [Qt.Key_BraceLeft]: "bracketleft", [Qt.Key_BracketRight]: "bracketright",
        [Qt.Key_BraceRight]: "bracketright", [Qt.Key_Backslash]: "backslash", [Qt.Key_Bar]: "backslash",
        [Qt.Key_QuoteLeft]: "grave", [Qt.Key_AsciiTilde]: "grave"
    })
    readonly property string shiftedDigits: ")!@#$%^&*("
    function comboFor(event) {
        const k = event.key;
        let name = names[k];
        if (!name && k >= Qt.Key_A && k <= Qt.Key_Z) name = String.fromCharCode(k);
        if (!name && k >= Qt.Key_0 && k <= Qt.Key_9) name = String.fromCharCode(k);
        if (!name && k >= Qt.Key_F1 && k <= Qt.Key_F24) name = "F" + (k - Qt.Key_F1 + 1);
        if (!name && event.text && shiftedDigits.includes(event.text)) name = String(shiftedDigits.indexOf(event.text));
        if (!name) return "";
        const m = event.modifiers, mods = [];
        if (m & Qt.MetaModifier) mods.push("SUPER");
        if (m & Qt.ControlModifier) mods.push("CTRL");
        if (m & Qt.AltModifier) mods.push("ALT");
        if (m & Qt.ShiftModifier) mods.push("SHIFT");
        return [...mods, name].join(" + ");
    }

    spacing: 12
    Component.onDestruction: stopEdit()

    Process {
        id: saver
        stderr: StdioCollector { id: saverErr }
        onExited: code => {
            if (code === 0) {
                tab.stopEdit();
                Quickshell.execDetached(["hyprctl", "reload"]);
            } else {
                tab.error = code === 2 ? "Already bound" : saverErr.text.trim() || "Could not save";
            }
        }
    }

    BarText {
        text: "Keybindings"
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }

    SearchField { id: search; Layout.fillWidth: true; placeholder: "Search keybindings" }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: ["All", ...Keybinds.categories]
            Rectangle {
                id: chip
                required property string modelData
                readonly property bool active: tab.category === modelData
                implicitWidth: chipText.implicitWidth + 24
                implicitHeight: 28
                radius: 14
                color: active ? Theme.primary : Theme.surface
                BarText {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData
                    font.pixelSize: 11
                    color: chip.active ? Theme.fgOnPrimary : Theme.fg
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tab.category = chip.modelData
                }
            }
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: tab.shown

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool isEditing: tab.editing === modelData.line
            width: ListView.view.width
            height: isEditing ? 92 : 44
            radius: Theme.rSmall
            color: isEditing ? Theme.surface : rowHover.hovered ? Theme.layer1 : "transparent"

            HoverHandler { id: rowHover }

            ColumnLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 6; bottomMargin: 6 }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    spacing: 14
                    KeyChips { keys: row.modelData.keys; Layout.preferredWidth: 260 }
                    BarText {
                        Layout.fillWidth: true
                        text: row.modelData.desc
                        elide: Text.ElideRight
                        color: Theme.fgVariant
                    }
                    BarText {
                        text: row.modelData.cat
                        font.pixelSize: 10
                        color: Theme.outline
                    }
                    BarText {
                        visible: row.modelData.editable && !row.isEditing
                        opacity: rowHover.hovered ? 1 : 0.35
                        text: String.fromCodePoint(0xf03eb) // md-pencil
                        font.pixelSize: 15
                        color: Theme.primary
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tab.startEdit(row.modelData)
                        }
                    }
                }

                RowLayout {
                    visible: row.isEditing
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 17
                        color: Theme.bg
                        border.width: 1
                        border.color: (tab.error || tab.conflict) ? Theme.error : Theme.primary

                        TextInput {
                            id: comboInput
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                            text: tab.combo
                            focus: row.isEditing
                            onTextEdited: { tab.combo = text; tab.error = ""; }
                            // A key with modifiers (or an F/Print key) is recorded; plain typing edits the text.
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Escape) { tab.stopEdit(); event.accepted = true; return; }
                                if (event.key === Qt.Key_Return && !(event.modifiers & ~Qt.KeypadModifier)) { tab.save(); event.accepted = true; return; }
                                const c = tab.comboFor(event);
                                const recorded = c && (event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)
                                    || /^(F\d+|Print)$/.test(c));
                                if (recorded) { tab.combo = c; tab.error = ""; event.accepted = true; }
                            }
                            BarText {
                                visible: !comboInput.text
                                anchors.verticalCenter: parent.verticalCenter
                                text: tab.error || "Press the new shortcut (Esc cancels)"
                                color: tab.error ? Theme.error : Theme.outline
                            }
                        }
                    }
                    BarText {
                        visible: (tab.error !== "" || tab.conflict !== null) && comboInput.text !== ""
                        text: tab.error || ("Conflicts with: " + tab.conflict?.desc)
                        color: Theme.error
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        Layout.maximumWidth: 220
                    }
                    Rectangle {
                        implicitWidth: 70
                        implicitHeight: 34
                        radius: 17
                        opacity: tab.conflict ? 0.45 : 1
                        color: Theme.primary
                        BarText { anchors.centerIn: parent; text: saver.running ? "…" : "Save"; color: Theme.fgOnPrimary; font.weight: Font.DemiBold }
                        MouseArea { anchors.fill: parent; enabled: !tab.conflict; cursorShape: tab.conflict ? Qt.ArrowCursor : Qt.PointingHandCursor; onClicked: tab.save() }
                    }
                    Rectangle {
                        implicitWidth: 70
                        implicitHeight: 34
                        radius: 17
                        color: Theme.surfaceAlt
                        BarText { anchors.centerIn: parent; text: "Cancel" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tab.stopEdit() }
                    }
                }
            }
        }
    }
}
