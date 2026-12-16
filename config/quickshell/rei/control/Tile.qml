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
    property bool active: false
    property bool more: false
    property bool compact: false
    signal clicked()
    signal moreClicked()
    readonly property bool usable: t.enabled

    Accessible.name: label + (sublabel ? ", " + sublabel : "")
    Accessible.role: Accessible.Button
    Accessible.onPressAction: if (usable) clicked()
    Layout.fillWidth: true
    implicitHeight: compact ? 56 : 72
    radius: active && usable ? 19 : height / 2
    scale: area.pressed || iconHit.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 115; easing.type: Easing.OutCubic } }
    Behavior on radius { NumberAnimation { duration: Theme.settle; easing.type: Easing.OutCubic } }
    color: !usable ? Theme.layer1 : active ? Theme.primary
        : area.containsMouse || iconHit.containsMouse ? Qt.tint(Theme.surfaceAlt, Qt.alpha(Theme.primary, 0.12)) : Theme.surfaceAlt
    Elevation { corner: t.radius; spread: 4; opacity: t.active && t.usable ? 0.7 : 0 }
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
        anchors.rightMargin: 16
        spacing: 10

        Item {
            implicitWidth: 32
            implicitHeight: 40
            Symbol {
                anchors.centerIn: parent
                icon: t.icon
                fill: t.active && t.usable
                font.pixelSize: 24
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fgVariant
            }
            MouseArea {
                anchors.fill: parent
                id: iconHit
                hoverEnabled: true
                anchors.margins: -6
                enabled: t.usable && !t.compact
                cursorShape: Qt.PointingHandCursor
                onClicked: t.clicked()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            BarText {
                Layout.fillWidth: true
                text: t.label
                font.pixelSize: 15
                font.weight: Font.Medium
                elide: Text.ElideRight
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fg
            }
            BarText {
                visible: t.sublabel !== ""
                Layout.fillWidth: true
                text: t.sublabel
                font.pixelSize: 13
                elide: Text.ElideRight
                opacity: t.active && t.usable ? 0.8 : 1.0
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fgVariant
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
