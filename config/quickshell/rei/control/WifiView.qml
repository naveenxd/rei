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
    property string error: ""
    readonly property var networks: (device?.networks.values ?? []).filter(n => n.name)
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
    signal back()

    spacing: 8
    Component.onCompleted: if (device) device.scannerEnabled = true
    Component.onDestruction: if (device) device.scannerEnabled = false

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

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 340)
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
                    BarText {
                        // md-wifi_strength_1..4
                        text: String.fromCodePoint([0xf091f, 0xf0922, 0xf0925, 0xf0928][Math.min(3, Math.floor(row.modelData.signalStrength * 4))])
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
                        text: row.modelData.stateChanging ? "…" : row.modelData.connected ? "Connected"
                            : (row.secured ? String.fromCodePoint(0xf033e) : "") // md-lock
                        font.pixelSize: 11
                        opacity: row.modelData.connected ? 0.85 : 1.0
                        color: row.modelData.connected ? Theme.fgOnPrimary : Theme.outline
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
}
