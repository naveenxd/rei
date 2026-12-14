import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick toggle card: icon left, label + state next to it in 2x3 mode, or centered icon-only
// when `compact` (3x2 mode) is enabled. `active` fills the card with Theme.primary and uses
// Theme.fgOnPrimary for contrast. With `more`, a chevron-right indicator opens the detail view
// (clicking the icon/tile toggles; clicking the chevron or card body in 2x3 opens details).
Rectangle {
    id: t
    property string icon   // Tabler name (IconFont.qml)
    property string label: ""
    property string sublabel: ""
    property bool sublabelFilled: false // kept for caller compatibility
    property bool active: false
    property bool more: false
    property bool compact: false
    signal clicked()
    signal moreClicked()
    readonly property bool usable: t.enabled

    Layout.fillWidth: true
    implicitHeight: compact ? 48 : 54
    radius: compact ? Theme.rSmall : Theme.rNormal
    clip: true
    color: !usable ? Theme.surface
        : active ? Theme.primary
        : area.containsMouse ? Theme.surfaceAlt : Theme.surface
    border.width: active && usable ? 0 : 1
    border.color: Theme.outlineVariant
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    // Centered icon-only layout for compact 3x2 mode, with an optional right chevron for `more`.
    Symbol {
        visible: t.compact
        anchors.centerIn: parent
        icon: t.icon
        fill: t.active && t.usable
        font.pixelSize: 22
        color: !t.usable ? Theme.outline
            : t.active ? Theme.fgOnPrimary : Theme.fgVariant
    }

    Item {
        visible: t.compact && t.more
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 28

        Symbol {
            anchors.centerIn: parent
            icon: "chevron-right"
            font.pixelSize: 14
            opacity: t.active && t.usable ? 0.75 : 0.85
            color: !t.usable ? Theme.outline
                : t.active ? Theme.fgOnPrimary : Theme.fgVariant
        }

        MouseArea {
            anchors.fill: parent
            enabled: t.usable && t.compact && t.more
            cursorShape: Qt.PointingHandCursor
            onClicked: t.moreClicked()
        }
    }

    // Standard 2x3 layout: icon + title + sublabel + optional chevron.
    RowLayout {
        visible: !t.compact
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        Item {
            implicitWidth: 28
            implicitHeight: 28

            Symbol {
                anchors.centerIn: parent
                icon: t.icon
                fill: t.active && t.usable
                font.pixelSize: 20
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fgVariant
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                enabled: t.usable && !t.compact
                cursorShape: Qt.PointingHandCursor
                onClicked: t.clicked()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            BarText {
                Layout.fillWidth: true
                text: t.label
                font.pixelSize: 12
                font.bold: true
                elide: Text.ElideRight
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fg
            }
            BarText {
                visible: t.sublabel !== ""
                Layout.fillWidth: true
                text: t.sublabel
                font.pixelSize: 10
                elide: Text.ElideRight
                opacity: t.active && t.usable ? 0.8 : 1.0
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.outline
            }
        }

        Symbol {
            visible: t.more
            icon: "chevron-right"
            font.pixelSize: 16
            opacity: t.active && t.usable ? 0.75 : 0.85
            color: !t.usable ? Theme.outline
                : t.active ? Theme.fgOnPrimary : Theme.fgVariant
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        z: -1
        enabled: t.usable
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (t.compact) {
                if (mouse.button === Qt.RightButton && t.more) t.moreClicked();
                else t.clicked();
            } else {
                if (t.more) t.moreClicked();
                else t.clicked();
            }
        }
    }
}
