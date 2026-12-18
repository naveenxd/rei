import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.bar

// Inline Bluetooth devices. The adapter discovers only while this view exists.
ColumnLayout {
    id: view
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name || d.deviceName)
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || (a.name || "").localeCompare(b.name || ""))
    property var managing: null
    property real menuY: 0
    signal back()

    function openManage(dev, anchorItem) {
        if (view.managing === dev) { view.managing = null; return; }
        view.managing = dev;
        const pt = anchorItem.mapToItem(listWrap, 0, anchorItem.height + 4);
        view.menuY = Math.max(4, Math.min(pt.y, Math.max(4, listWrap.height - menuBox.implicitHeight - 4)));
    }

    spacing: 8
    Component.onCompleted: if (adapter?.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false

    DetailHeader {
        title: "Bluetooth"
        checked: view.adapter?.enabled ?? false
        busy: view.adapter?.discovering ?? false
        onBack: view.back()
        onToggled: if (view.adapter) {
            if (!view.adapter.enabled) Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
            view.adapter.enabled = !view.adapter.enabled;
            if (view.adapter.enabled) view.adapter.discovering = true;
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.outlineVariant
    }

    BarText {
        visible: !view.adapter
        text: "No Bluetooth adapter"
        color: Theme.outline
    }

    Item {
        id: listWrap
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(btList.contentHeight, 340)

        ListView {
            id: btList
            anchors.fill: parent
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: view.devices

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                    || modelData.state === BluetoothDeviceState.Disconnecting
                property bool connectAfterPair: false
                width: ListView.view.width
                height: 44
                radius: Theme.rSmall
                color: modelData.connected ? Theme.primary : rowArea.containsMouse ? Theme.surfaceAlt : Theme.surface
                border.width: modelData.connected ? 0 : 1
                border.color: Theme.outlineVariant
                Behavior on color { ColorAnimation { duration: Theme.anim } }

                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const d = row.modelData;
                        view.managing = null;
                        if (row.busy) return;
                        if (d.connected) d.disconnect();
                        else if (d.paired) d.connect();
                        else { d.trusted = true; row.connectAfterPair = true; d.pair(); }
                    }
                }

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 10
                    BarText {
                        text: String.fromCodePoint(row.modelData.icon.includes("audio") || row.modelData.icon.includes("head") ? 0xf02cb // md-headphones
                            : row.modelData.icon.includes("phone") ? 0xf011c // md-cellphone
                            : row.modelData.icon.includes("input") ? 0xf030c : 0xf00af) // md-keyboard / md-bluetooth
                        font.pixelSize: 16
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: row.modelData.name || row.modelData.deviceName
                        elide: Text.ElideRight
                        font.weight: (row.modelData.connected) ? Font.DemiBold : Font.Normal
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.fg
                    }
                    BarText {
                        text: row.busy ? "…" : row.modelData.connected
                            ? (row.modelData.batteryAvailable ? Math.round(row.modelData.battery * 100) + "%" : "Connected")
                            : row.modelData.paired ? "Paired" : "Pair"
                        font.pixelSize: 11
                        opacity: row.modelData.connected ? 0.85 : 1.0
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.outline
                    }
                    Rectangle {
                        id: dotsBtn
                        visible: row.modelData.paired
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: dotsArea.containsMouse ? Qt.alpha(row.modelData.connected ? Theme.fgOnPrimary : Theme.fg, 0.14) : "transparent"
                        Symbol {
                            anchors.centerIn: parent
                            icon: "dots-vertical"
                            font.pixelSize: 14
                            color: row.modelData.connected ? Theme.fgOnPrimary : Theme.fgVariant
                        }
                        MouseArea {
                            id: dotsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.openManage(row.modelData, dotsBtn)
                        }
                    }
                }
                Connections {
                    target: row.modelData
                    function onPairedChanged() {
                        if (row.modelData.paired && row.connectAfterPair) { row.connectAfterPair = false; row.modelData.connect(); }
                    }
                }
            }
        }

        // Click outside to close the floating tooltip menu.
        MouseArea {
            visible: view.managing !== null
            anchors.fill: parent
            z: 10
            onClicked: view.managing = null
        }

        // Compact floating tooltip menu for paired Bluetooth devices.
        Rectangle {
            id: menuBox
            visible: view.managing !== null
            z: 20
            anchors.right: parent.right
            anchors.rightMargin: 6
            y: view.menuY
            width: 210
            implicitHeight: menuCol.implicitHeight + 16
            radius: Theme.rSmall
            color: Theme.bg
            border.width: 1
            border.color: Theme.outlineVariant
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: menuCol
                anchors { fill: parent; margins: 8 }
                spacing: 6
                BarText {
                    Layout.fillWidth: true
                    text: view.managing ? (view.managing.name || view.managing.deviceName) : ""
                    elide: Text.ElideRight
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.fgVariant
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Symbol {
                        icon: "bolt"
                        font.pixelSize: 13
                        color: (view.managing?.trusted ?? false) ? Theme.primary : Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: "Trusted (auto)"
                        font.pixelSize: 12
                    }
                    Switch {
                        checked: view.managing?.trusted ?? false
                        onToggled: if (view.managing) view.managing.trusted = !view.managing.trusted
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: Theme.rSmall - 2
                    color: forgetArea.containsMouse ? Qt.alpha(Theme.error, 0.22) : Qt.alpha(Theme.error, 0.12)
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Symbol { icon: "trash"; font.pixelSize: 13; color: Theme.error }
                        BarText { text: "Forget device"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.error }
                    }
                    MouseArea {
                        id: forgetArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const d = view.managing;
                            view.managing = null;
                            d?.forget();
                        }
                    }
                }
            }
        }
    }
}
