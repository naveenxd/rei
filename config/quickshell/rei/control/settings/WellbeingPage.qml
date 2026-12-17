import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs
import qs.bar
import qs.control
import qs.services

// Screen Time: today, the last 7 days, and per-app usage breakdown.
Page {
    id: page
    title: "Screen Time"

    // Selected day (bar clicked); today by default.
    property string day: ScreenTime.today
    readonly property var dayData: ScreenTime.days[day] ?? { total: 0, apps: {} }
    readonly property var week: {
        const out = [];
        for (let i = 6; i >= 0; i--) {
            const d = new Date();
            d.setDate(d.getDate() - i);
            const k = ScreenTime.key(d);
            out.push({ key: k, label: i === 0 ? "Today" : Qt.formatDate(d, "ddd"), total: ScreenTime.days[k]?.total ?? 0 });
        }
        return out;
    }
    readonly property real weekMax: Math.max(3600, ...week.map(d => d.total))
    readonly property real weekAvg: week.reduce((a, d) => a + d.total, 0) / Math.max(1, week.filter(d => d.total > 0).length)
    readonly property var apps: Object.entries(dayData.apps).map(([id, s]) => ({ id, s })).sort((a, b) => b.s - a.s)
    // Rows shown: top 12 apps plus one Other row with the rest, so rows always sum to the total.
    readonly property var rows: {
        if (apps.length <= 12) return apps;
        const rest = apps.slice(12).reduce((a, d) => a + d.s, 0);
        return [...apps.slice(0, 12), { id: "", s: rest }];
    }

    function fmt(s) {
        if (s > 0 && s < 60) return "< 1m";
        const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60);
        return h ? h + "h " + m + "m" : m + "m";
    }
    function appName(id) {
        if (id === "_desktop") return "Desktop";
        if (!id) return "Other";
        void DesktopEntries.applications.values; // re-run once entries load
        return DesktopEntries.heuristicLookup(id)?.name ?? id;
    }

    BarText {
        visible: !Prefs.screenTime
        text: "Screen time tracking is off (Features)."
        color: Theme.tertiary
    }

    // --- Summary ---
    Card {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 24
            ColumnLayout {
                spacing: 2
                BarText {
                    text: page.day === ScreenTime.today ? "Screen time today" : Qt.formatDate(new Date(page.day + "T12:00:00"), "dddd, d MMM")
                    color: Theme.fgVariant
                }
                BarText { text: page.fmt(page.dayData.total); font.pixelSize: 34; font.weight: Font.DemiBold }
                BarText {
                    visible: page.weekAvg > 0
                    text: "7-day average " + page.fmt(page.weekAvg)
                    font.pixelSize: 11
                    color: Theme.outline
                }
            }
            Item { Layout.fillWidth: true }

            // 7-day bars; click a day to see its apps.
            RowLayout {
                spacing: 10
                Repeater {
                    model: page.week
                    ColumnLayout {
                        id: bar
                        required property var modelData
                        readonly property bool selected: modelData.key === page.day
                        spacing: 4
                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 22
                            implicitHeight: 90
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(4, parent.height * bar.modelData.total / page.weekMax)
                                radius: 6
                                color: bar.selected ? Theme.primary : Theme.surfaceAlt
                            }
                        }
                        BarText {
                            Layout.alignment: Qt.AlignHCenter
                            text: bar.modelData.label
                            font.pixelSize: 10
                            font.weight: (bar.selected) ? Font.DemiBold : Font.Normal
                            color: bar.selected ? Theme.primary : Theme.fgVariant
                        }
                        TapHandler { onTapped: page.day = bar.modelData.key }
                    }
                }
            }
        }
    }

    // --- Apps ---
    Card {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            SectionLabel { text: "Apps"; Layout.fillWidth: true }
            BarText {
                visible: page.day !== ScreenTime.today
                text: "Back to today"
                font.pixelSize: 11
                color: Theme.primary
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: page.day = ScreenTime.today }
            }
            BarText {
                visible: page.dayData.total > 0
                text: "Clear day"
                font.pixelSize: 11
                color: Theme.outline
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: ScreenTime.clearDay(page.day) }
            }
        }
        BarText {
            visible: page.rows.length === 0
            text: "No screen time recorded for this day yet."
            color: Theme.outline
        }
        // Other (id "") has no icon; Icons.forApp("") is "", so the slot stays empty by design.
        Repeater {
            model: page.rows
            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: 12
                Item {
                    implicitWidth: 26
                    implicitHeight: 26
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 26
                        visible: row.modelData.id !== "" && row.modelData.id !== "_desktop"
                        source: visible ? Icons.forApp(row.modelData.id) : ""
                    }
                    Symbol {
                        anchors.centerIn: parent
                        visible: row.modelData.id === "_desktop"
                        icon: "device-desktop"
                        font.pixelSize: 20
                        color: Theme.fgVariant
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        BarText { text: row.modelData.id ? page.appName(row.modelData.id) : "Other"; Layout.fillWidth: true; elide: Text.ElideRight }
                        BarText {
                            visible: page.dayData.total > 0
                            text: Math.max(1, Math.round(row.modelData.s / page.dayData.total * 100)) + "%"
                            font.pixelSize: 11
                            color: Theme.outline
                        }
                        BarText { text: page.fmt(row.modelData.s); color: Theme.fgVariant }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: Theme.surfaceAlt
                        Rectangle {
                            width: parent.width * row.modelData.s / Math.max(1, page.apps[0].s)
                            height: parent.height
                            radius: 2
                            color: Theme.primary
                        }
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                BarText { text: "Keep counting when idle" }
                BarText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.pixelSize: 11
                    color: Theme.outline
                    text: "Treat every focused window like a media player (ignores the 2-minute idle pause). Stay awake (Caffeine) also keeps counting."
                }
            }
            Switch { checked: Prefs.screenTimeAlways; onToggled: Prefs.screenTimeAlways = !checked }
        }
    }

    BarText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.outline
        text: "Stored on this computer only, for 30 days."
    }
}
