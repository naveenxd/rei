import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: cal
    property date shown: new Date()
    readonly property string todayKey: new Date().toDateString()
    readonly property bool isCurrentMonth: {
        const n = new Date();
        return shown.getFullYear() === n.getFullYear() && shown.getMonth() === n.getMonth();
    }

    function shift(months: int) {
        cal.shown = new Date(shown.getFullYear(), shown.getMonth() + months, 1);
    }

    // Shown inside a BarPopup, which draws the background.
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight
    color: "transparent"

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: prevArea.containsMouse ? Theme.surfaceAlt : "transparent"
                BarText { anchors.centerIn: parent; text: "‹"; font.pixelSize: 17 }
                MouseArea { id: prevArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift(-1) }
            }
            BarText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.weight: Font.DemiBold
                text: Qt.formatDate(cal.shown, "MMMM yyyy")
                MouseArea {
                    anchors.fill: parent
                    cursorShape: cal.isCurrentMonth ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: if (!cal.isCurrentMonth) cal.shown = new Date()
                }
            }
            Rectangle {
                visible: !cal.isCurrentMonth
                implicitWidth: todayLabel.implicitWidth + 12
                implicitHeight: 22
                radius: 11
                color: todayArea.containsMouse ? Theme.primaryContainer : Theme.surface
                BarText {
                    id: todayLabel
                    anchors.centerIn: parent
                    text: "Today"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: todayArea.containsMouse ? Theme.fgOnPrimaryContainer : Theme.primary
                }
                MouseArea { id: todayArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shown = new Date() }
            }
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: nextArea.containsMouse ? Theme.surfaceAlt : "transparent"
                BarText { anchors.centerIn: parent; text: "›"; font.pixelSize: 17 }
                MouseArea { id: nextArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift(1) }
            }
        }

        Grid {
            columns: 7
            spacing: 2

            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                BarText {
                    required property string modelData
                    width: 32
                    height: 24
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.outline
                    text: modelData
                }
            }

            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    // Monday-first grid starting on the week that contains the 1st.
                    readonly property date day: {
                        const first = new Date(cal.shown.getFullYear(), cal.shown.getMonth(), 1);
                        return new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + index);
                    }
                    readonly property bool inMonth: day.getMonth() === cal.shown.getMonth()
                    readonly property bool isToday: day.toDateString() === cal.todayKey

                    width: 32
                    height: 28
                    radius: Theme.rSmall
                    color: isToday ? Theme.primary : "transparent"

                    BarText {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        color: parent.isToday ? Theme.fgOnPrimary : parent.inMonth ? Theme.fg : Theme.outline
                    }
                }
            }
        }
    }
}
