import QtQuick
import QtQuick.Layouts
import qs
import qs.bar

// Quick toggle row-card: icon bubble left, label + state word next to it, chevron right when
// `more` is set. `active` fills the card with the accent container and fills the icon.
// `enabled: false` dims the card and blocks clicks (e.g. a toggle whose backend is missing).
// With `more`, the card opens a detail view (moreClicked) and only the icon toggles;
// without `more` the whole card toggles.
Rectangle {
    id: t
    property string icon   // Tabler name (IconFont.qml)
    property string label: ""
    property string sublabel: ""
    property bool sublabelFilled: false // draw sublabel in the accent color (connected device)
    property bool active: false
    property bool more: false
    signal clicked()
    signal moreClicked()
    readonly property bool usable: t.enabled

    Layout.fillWidth: true
    implicitHeight: 56
    radius: Theme.rNormal
    clip: true
    color: !usable ? Theme.surface
        : active ? Theme.primaryContainer
        : area.containsMouse ? Theme.surfaceAlt : Theme.surface
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            implicitWidth: 36
            implicitHeight: 36
            radius: 18
            color: !t.usable ? Theme.surfaceAlt
                : t.active ? Theme.primary : Theme.surfaceAlt
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Symbol {
                anchors.centerIn: parent
                icon: t.icon
                fill: t.active && t.usable
                font.pixelSize: 20
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimary : Theme.fg
            }
            // A real MouseArea on the bubble (instead of a z:-1 one under the tile) so the
            // toggle still works when `more` is on — and so disabled tiles really block input.
            MouseArea {
                anchors.fill: parent
                enabled: t.usable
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
                font.bold: true
                elide: Text.ElideRight
                color: !t.usable ? Theme.outline
                    : t.active ? Theme.fgOnPrimaryContainer : Theme.fg
            }
            BarText {
                visible: t.sublabel !== ""
                Layout.fillWidth: true
                text: t.sublabel
                font.pixelSize: 10
                elide: Text.ElideRight
                color: !t.usable ? Theme.outline
                    : t.sublabelFilled ? Theme.primary : Theme.fgVariant
            }
        }
        Symbol {
            visible: t.more
            icon: "chevron-right"
            font.pixelSize: 16
            color: !t.usable ? Theme.outline
                : t.active ? Theme.fgOnPrimaryContainer : Theme.fgVariant
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        // Behind the icon bubble above: with `more` this opens the detail view, without it clicks
        // that miss the bubble still toggle. The bubble's own MouseArea sits on top.
        z: -1
        enabled: t.usable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: t.more ? t.moreClicked() : t.clicked()
    }
}
