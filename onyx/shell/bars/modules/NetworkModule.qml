import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "network"

    readonly property var devices: Networking.devices.values || []
    readonly property bool wifi: root.devices.some((device) => {
        return device.type === DeviceType.Wifi && device.connected;
    })
    readonly property bool wired: root.devices.some((device) => {
        return device.type === DeviceType.Wired && device.connected;
    })
    readonly property string icon: root.wifi ? "network-wireless-signal-excellent-symbolic" : (root.wired ? "network-wired-symbolic" : "network-offline-symbolic")

    implicitWidth: Theme.dp(42)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.dp(17)
            source: Quickshell.iconPath(root.icon, "network-wireless")
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Onyx.openPanel("control")
    }
}
