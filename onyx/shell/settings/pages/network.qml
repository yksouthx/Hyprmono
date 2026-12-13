import QtQuick
import Quickshell
import Quickshell.Networking
import "../controls"
import qs

PageShell {
    id: root

    readonly property var wifiDevice: (Networking.devices.values || []).find((device) => {
        return device.type === DeviceType.Wifi;
    })
    readonly property var networks: root.wifiDevice
        ? (root.wifiDevice.networks.values || []).slice().sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            return (b.signalStrength || 0) - (a.signalStrength || 0);
        })
        : []
    readonly property var wired: (Networking.devices.values || []).filter((device) => device.type === DeviceType.Wired)

    property var selectedNetwork: null
    property string password: ""
    property string error: ""

    title: "Network"
    subtitle: "Wi-Fi and wired state through NetworkManager."

    ToggleRow {
        width: parent.width
        label: "Wi-Fi"
        description: Networking.wifiEnabled ? "Radio enabled" : "Radio disabled"
        checked: Networking.wifiEnabled
        onToggled: (value) => Networking.wifiEnabled = value
    }

    ActionRow {
        width: parent.width
        visible: root.wifiDevice !== null
        label: "Scan for networks"
        description: root.wifiDevice && root.wifiDevice.scannerEnabled ? "Scan in progress" : "Refresh nearby Wi-Fi networks"
        buttonText: "Scan"
        onClicked: {
            if (root.wifiDevice) {
                root.wifiDevice.scannerEnabled = true;
                scanTimer.restart();
            }
        }
    }

    Text {
        text: "Available networks"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
        visible: Networking.wifiEnabled
    }

    Repeater {
        model: root.networks.slice(0, 12)

        Rectangle {
            width: parent.width
            height: Theme.dp(36)
            radius: Theme.radiusSmall
            color: hover.containsMouse ? Theme.hover : (modelData.connected ? Theme.accentSoft : "transparent")
            border.width: 1
            border.color: modelData.connected ? Theme.accentBorder : "transparent"

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(8)
                anchors.rightMargin: Theme.dp(8)
                spacing: Theme.dp(7)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.connected ? "●" : "○"
                    color: modelData.connected ? Theme.success : Theme.muted
                    font.pixelSize: Theme.fs(9)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.dp(90)
                    text: modelData.name
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                    elide: Text.ElideRight
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.known ? "saved" : (modelData.security === WifiSecurityType.Open ? "open" : "secure")
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.connect(modelData)
            }
        }
    }

    Row {
        width: parent.width
        spacing: Theme.dp(6)
        visible: root.selectedNetwork !== null

        Rectangle {
            width: parent.width - Theme.dp(82)
            height: Theme.dp(30)
            radius: Theme.radiusSmall
            color: Theme.surfaceAlt
            border.width: 1
            border.color: passwordInput.activeFocus ? Theme.accentBorder : Theme.border

            TextInput {
                id: passwordInput
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(8)
                anchors.rightMargin: Theme.dp(8)
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                echoMode: TextInput.Password
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(10)
                onTextChanged: root.password = text
                onAccepted: root.submitPassword()
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(8)
                verticalAlignment: Text.AlignVCenter
                text: root.selectedNetwork ? "Password for " + root.selectedNetwork.name : ""
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                visible: passwordInput.text.length === 0
                elide: Text.ElideRight
            }
        }

        Rectangle {
            width: Theme.dp(76)
            height: Theme.dp(30)
            radius: Theme.radiusSmall
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: "Connect"
                color: Theme.onAccent
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.submitPassword()
            }
        }
    }

    Text {
        width: parent.width
        visible: root.error !== ""
        text: root.error
        color: Theme.danger
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        text: "Wired interfaces"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
        visible: root.wired.length > 0
    }

    Repeater {
        model: root.wired

        InfoRow {
            width: parent.width
            label: modelData.name
            value: modelData.connected ? "connected" : (modelData.state || "disconnected")
        }
    }

    ActionRow {
        width: parent.width
        label: "Open control center"
        description: "Manage network, Bluetooth, audio and power together"
        buttonText: "Open"
        onClicked: {
            Onyx.closePanels();
            Onyx.openPanel("control");
        }
    }

    Timer {
        id: scanTimer
        interval: 8000
        onTriggered: if (root.wifiDevice) root.wifiDevice.scannerEnabled = false
    }

    function connect(network) {
        if (!network)
            return ;
        if (network.connected) {
            network.disconnect();
            return ;
        }
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
            return ;
        }
        root.selectedNetwork = network;
        root.password = "";
        passwordInput.text = "";
        root.error = "";
        passwordInput.forceActiveFocus();
    }

    function submitPassword() {
        if (!root.selectedNetwork || root.password.length === 0)
            return ;
        root.selectedNetwork.connectWithPsk(root.password);
        root.selectedNetwork = null;
        root.password = "";
        passwordInput.text = "";
    }
}
