import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs
import qs.bar

// Inline Wi-Fi list. NetworkManager scans only while this view exists (scannerEnabled).
ColumnLayout {
    id: view
    required property var device // WifiDevice
    property string asking: ""   // network awaiting a password
    property string managing: "" // saved network showing tooltip menu
    property real menuY: 0
    property bool autoConnect: false
    property string error: ""
    readonly property var networks: (device?.networks.values ?? []).filter(n => n.name)
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
    signal back()

    spacing: 8
    Component.onCompleted: if (device) device.scannerEnabled = true
    Component.onDestruction: if (device) device.scannerEnabled = false

    // Read current connection.autoconnect when a saved network's menu opens.
    Process {
        id: autoRead
        stdout: StdioCollector {
            onStreamFinished: view.autoConnect = text.trim() === "yes"
        }
    }
    Process {
        id: nmAction
        onExited: code => {
            if (code === 0) view.managing = "";
        }
    }
    function openManage(ssid, anchorItem) {
        if (view.managing === ssid) { view.managing = ""; return; }
        view.asking = "";
        view.managing = ssid;
        const pt = anchorItem.mapToItem(listWrap, 0, anchorItem.height + 4);
        view.menuY = Math.max(4, Math.min(pt.y, Math.max(4, listWrap.height - menuBox.implicitHeight - 4)));
        view.autoConnect = false;
        autoRead.running = false;
        autoRead.command = ["nmcli", "-g", "connection.autoconnect", "connection", "show", ssid];
        autoRead.running = true;
    }

    // Unknown secured network: nmcli with the password as its own argument (no shell).
    Process {
        id: join
        property string ssid
        stdout: StdioCollector {}
        stderr: StdioCollector { onStreamFinished: view.error = text.trim().split("\n").pop() }
        onExited: code => { if (code === 0) { view.asking = ""; view.error = ""; } }
    }

    DetailHeader {
        title: "Wi-Fi"
        checked: Networking.wifiEnabled
        busy: view.networks.length === 0 && Networking.wifiEnabled
        onBack: view.back()
        onToggled: Quickshell.execDetached(["nmcli", "radio", "wifi", Networking.wifiEnabled ? "off" : "on"])
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.outlineVariant
    }

    Item {
        id: listWrap
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(wifiList.contentHeight, 340)

        ListView {
            id: wifiList
            anchors.fill: parent
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: view.networks

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool secured: modelData.security !== WifiSecurityType.Open
            readonly property bool askingHere: view.asking === modelData.name
            width: ListView.view.width
            height: askingHere ? 96 : 44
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
                    const n = row.modelData;
                    view.error = "";
                    view.managing = "";
                    if (n.connected) n.disconnect();
                    else if (n.known || !row.secured) n.connect();
                    else view.asking = view.asking === n.name ? "" : n.name;
                }
            }

            ColumnLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 6; bottomMargin: 6 }
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    spacing: 10
                    Symbol {
                        icon: ["wifi-0", "wifi-1", "wifi-2", "wifi"][Math.min(3, Math.floor(row.modelData.signalStrength * 4))]
                        font.pixelSize: 16
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        elide: Text.ElideRight
                        font.weight: (row.modelData.connected) ? Font.DemiBold : Font.Normal
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.fg
                    }
                    BarText {
                        visible: row.modelData.stateChanging || row.modelData.connected
                        text: row.modelData.stateChanging ? "…" : "Connected"
                        font.pixelSize: 11
                        opacity: row.modelData.connected ? 0.85 : 1.0
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.outline
                    }
                    Symbol {
                        visible: !row.modelData.connected && !row.modelData.stateChanging && row.secured
                        icon: "lock"
                        font.pixelSize: 13
                        color: Theme.outline
                    }
                    Rectangle {
                        id: dotsBtn
                        visible: row.modelData.known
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
                            onClicked: view.openManage(row.modelData.name, dotsBtn)
                        }
                    }
                }
                RowLayout {
                    visible: row.askingHere
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 17
                        color: Theme.bg
                        border.width: 1
                        border.color: view.error ? Theme.error : Theme.outlineVariant
                        TextInput {
                            id: pw
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            focus: row.askingHere
                            onAccepted: connectBtn.go()
                            BarText {
                                visible: !pw.text
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.error || "Password"
                                color: view.error ? Theme.error : Theme.outline
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }
                    }
                    Rectangle {
                        id: connectBtn
                        function go() {
                            if (!pw.text || join.running) return;
                            join.command = ["nmcli", "device", "wifi", "connect", row.modelData.name, "password", pw.text];
                            join.running = true;
                            pw.text = "";
                        }
                        implicitWidth: 84
                        implicitHeight: 34
                        radius: 17
                        color: Theme.primary
                        BarText {
                            anchors.centerIn: parent
                            text: join.running ? "…" : "Connect"
                            color: Theme.fgOnPrimary
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: connectBtn.go()
                        }
                    }
                }
            }
        }
        }

        // Click outside to close the floating tooltip menu.
        MouseArea {
            visible: view.managing !== ""
            anchors.fill: parent
            z: 10
            onClicked: view.managing = ""
        }

        // Compact floating tooltip menu for saved Wi-Fi networks.
        Rectangle {
            id: menuBox
            visible: view.managing !== ""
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
            MouseArea { anchors.fill: parent } // keep clicks inside menu from closing it

            ColumnLayout {
                id: menuCol
                anchors { fill: parent; margins: 8 }
                spacing: 6
                BarText {
                    Layout.fillWidth: true
                    text: view.managing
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
                        color: view.autoConnect ? Theme.primary : Theme.fgVariant
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: "Auto-connect"
                        font.pixelSize: 12
                    }
                    Switch {
                        checked: view.autoConnect
                        onToggled: {
                            const next = !view.autoConnect;
                            view.autoConnect = next;
                            Quickshell.execDetached(["nmcli", "connection", "modify", view.managing, "connection.autoconnect", next ? "yes" : "no"]);
                        }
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
                        BarText { text: "Forget network"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.error }
                    }
                    MouseArea {
                        id: forgetArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (nmAction.running) return;
                            nmAction.command = ["nmcli", "connection", "delete", view.managing];
                            nmAction.running = true;
                        }
                    }
                }
            }
        }
    }
}
