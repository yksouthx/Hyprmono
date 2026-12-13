import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "battery"

    readonly property var battery: UPower.displayDevice
    readonly property bool present: root.battery !== null && root.battery.isLaptopBattery === true
    readonly property real percent: root.battery ? root.battery.percentage * 100 : 0
    readonly property bool charging: root.battery && (root.battery.state === UPowerDeviceState.Charging || root.battery.state === UPowerDeviceState.FullyCharged)
    readonly property string icon: root.charging
        ? "battery-good-charging-symbolic"
        : (root.percent > 80 ? "battery-full-symbolic" : (root.percent > 40 ? "battery-good-symbolic" : (root.percent > 15 ? "battery-low-symbolic" : "battery-empty-symbolic")))

    implicitWidth: root.present ? Theme.dp(58) : 0
    implicitHeight: Theme.barHeight
    visible: root.present

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Row {
            anchors.centerIn: parent
            spacing: Theme.dp(4)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(17)
                source: Quickshell.iconPath(root.icon, "battery-good")
                opacity: root.percent < 15 ? 0.8 : 1
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(root.percent) + "%"
                color: root.percent < 15 ? Theme.danger : Theme.fg
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(9)
            }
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
