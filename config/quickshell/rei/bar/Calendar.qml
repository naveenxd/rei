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

    // Shown inside a BarPopup, which draws the background.
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight
    color: "transparent"

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 14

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
                font.weight: Font.DemiBold
                font.pixelSize: 18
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
                    width: 38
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

                    width: 38
                    height: 34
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

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 98
            radius: Theme.rNormal
            color: Theme.lifted
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                RowLayout {
                    Symbol { icon: "leaf"; color: Theme.primary; font.pixelSize: 18 }
                    BarText { text: "Focus"; Layout.fillWidth: true; font.weight: Font.Medium }
                    BarText { text: FocusTimer.active ? FocusTimer.label : "Minutes"; color: Theme.fgVariant }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 3
                    radius: 2
                    color: Theme.surfaceAlt
                    Rectangle {
                        height: parent.height
                        radius: 2
                        width: FocusTimer.active ? parent.width * FocusTimer.remaining / FocusTimer.total : 0
                        color: Theme.primary
                        Behavior on width { NumberAnimation { duration: Theme.settle } }
                    }
                }
                RowLayout {
                    spacing: 6
                    Repeater {
                        model: FocusTimer.active ? [0, -1] : [15, 25, 50]
                        Pill {
                            id: preset
                            required property int modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            interactive: true
                            color: hovered ? Theme.primary : Theme.primaryContainer
                            onClicked: {
                                if (modelData > 0) FocusTimer.start(modelData);
                                else if (modelData === 0) FocusTimer.togglePause();
                                else FocusTimer.stop();
                            }
                            BarText {
                                text: preset.modelData > 0 ? preset.modelData : preset.modelData < 0 ? "Stop" : FocusTimer.paused ? "Resume" : "Pause"
                                color: preset.hovered ? Theme.fgOnPrimary : Theme.fgOnPrimaryContainer
                            }
                        }
                    }
                }
            }
        }
    }
}
