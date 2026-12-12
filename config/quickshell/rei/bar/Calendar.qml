import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: cal
    property date shown: new Date()
    readonly property string todayKey: new Date().toDateString()

    function shift(months: int) {
        cal.shown = new Date(shown.getFullYear(), shown.getMonth() + months, 1);
    }

    implicitWidth: col.implicitWidth + 24
    implicitHeight: col.implicitHeight + 24
    radius: Theme.rNormal
    color: Theme.bg
    border.width: 1
    border.color: Theme.surfaceAlt

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            BarText {
                text: "‹"
                font.pixelSize: 18
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: cal.shift(-1) }
            }
            BarText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.bold: true
                text: Qt.formatDate(cal.shown, "MMMM yyyy")
            }
            BarText {
                text: "›"
                font.pixelSize: 18
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: cal.shift(1) }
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
