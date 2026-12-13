import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var battery: UPower.displayDevice
    readonly property bool present: battery !== null && battery.isLaptopBattery === true
    readonly property real percent: battery ? battery.percentage * 100 : 0
    readonly property bool charging: battery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged)
    readonly property int minutes: battery && battery.timeToEmpty > 0 ? Math.floor(battery.timeToEmpty / 60) : -1

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)
        visible: root.present

        Text {
            text: "Battery"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width
            spacing: Theme.dp(10)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(34)
                source: Quickshell.iconPath(root.charging ? "battery-good-charging" : (root.percent > 80 ? "battery-full" : (root.percent > 40 ? "battery-good" : (root.percent > 15 ? "battery-low" : "battery-empty"))), "battery-good")
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(48)
                spacing: 1

                Text {
                    text: Math.round(root.percent) + "%"
                    color: root.percent < 15 ? Theme.danger : Theme.fg
                    font.family: Theme.displayFont
                    font.pixelSize: Theme.fs(24)
                    font.weight: Font.Light
                }

                Text {
                    text: root.charging ? "Charging" : (root.minutes > 0 ? root.minutes + " min remaining" : "On battery")
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.dp(6)
            radius: height / 2
            color: Theme.surfaceHigh

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.percent / 100))
                height: parent.height
                radius: height / 2
                color: root.percent < 15 ? Theme.danger : (root.charging ? Theme.success : Theme.accent)
            }
        }

        Text {
            text: root.charging ? "Plugged in" : (root.percent < 15 ? "Connect a charger" : "Battery healthy")
            color: root.percent < 15 ? Theme.danger : Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !root.present
        text: "No battery detected"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(11)
    }
}
