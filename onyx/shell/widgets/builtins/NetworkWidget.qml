import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Networking
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var devices: Networking.devices.values || []
    readonly property var wifiDevice: root.devices.find((device) => {
        return device.type === DeviceType.Wifi;
    })
    readonly property var connectedNetwork: root.wifiDevice ? (root.wifiDevice.networks.values || []).find((network) => {
        return network.connected;
    }) : null
    readonly property bool wired: root.devices.some((device) => {
        return device.type === DeviceType.Wired && device.connected;
    })

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)

        Text {
            text: "Network"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width
            spacing: Theme.dp(8)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(24)
                source: Quickshell.iconPath(root.connectedNetwork ? "network-wireless-signal-excellent" : (root.wired ? "network-wired" : "network-wireless-offline"), "network-wireless")
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(36)
                spacing: 1

                Text {
                    width: parent.width
                    text: root.connectedNetwork ? root.connectedNetwork.name : (root.wired ? "Wired connection" : (Networking.wifiEnabled ? "Not connected" : "Wi-Fi disabled"))
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(11)
                    elide: Text.ElideRight
                }

                Text {
                    text: root.connectedNetwork ? Math.round((root.connectedNetwork.signalStrength || 0) * 100) + "% signal" : (Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off")
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(9)
                }
            }
        }

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Rectangle {
                width: (parent.width - Theme.dp(6)) / 2
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: wifiHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Networking.wifiEnabled ? Theme.accentBorder : Theme.border

                Text {
                    anchors.centerIn: parent
                    text: Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: wifiHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            Rectangle {
                width: (parent.width - Theme.dp(6)) / 2
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: controlHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "Manage"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: controlHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Onyx.openPanel("control")
                }
            }
        }
    }
}
