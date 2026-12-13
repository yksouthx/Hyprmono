import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../controls"
import qs

PageShell {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: root.adapter ? (root.adapter.devices.values || []) : []

    title: "Bluetooth"
    subtitle: "Adapter state and paired or nearby devices."

    InfoRow {
        width: parent.width
        label: "Adapter"
        value: root.adapter ? (root.adapter.name || "Bluetooth adapter") : "No Bluetooth adapter"
        warning: root.adapter === null
    }

    ToggleRow {
        width: parent.width
        visible: root.adapter !== null
        label: "Bluetooth"
        description: root.adapter && root.adapter.enabled ? "Powered on" : "Powered off"
        checked: root.adapter ? root.adapter.enabled : false
        onToggled: (value) => {
            if (root.adapter)
                root.adapter.enabled = value;
        }
    }

    ToggleRow {
        width: parent.width
        visible: root.adapter !== null && root.adapter.enabled
        label: "Discoverable"
        description: "Allow nearby devices to find this computer"
        checked: root.adapter ? root.adapter.discoverable : false
        onToggled: (value) => {
            if (root.adapter)
                root.adapter.discoverable = value;
        }
    }

    ActionRow {
        width: parent.width
        visible: root.adapter !== null && root.adapter.enabled
        label: "Scan for devices"
        description: root.adapter && root.adapter.discovering ? "Scan in progress" : "Find nearby Bluetooth devices"
        buttonText: "Scan"
        onClicked: {
            if (root.adapter) {
                root.adapter.discovering = true;
                scanTimer.restart();
            }
        }
    }

    Text {
        text: "Devices"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
        visible: root.devices.length > 0
    }

    Repeater {
        model: root.devices.slice(0, 12)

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
                    text: modelData.name || modelData.deviceName || "Device"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                    elide: Text.ElideRight
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.paired ? "paired" : ""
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
                onClicked: modelData.connected = !modelData.connected
            }
        }
    }

    Text {
        width: parent.width
        visible: root.adapter === null
        text: "No Bluetooth adapter was found. Check that bluez is installed and the service is running."
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Timer {
        id: scanTimer
        interval: 12000
        onTriggered: if (root.adapter) root.adapter.discovering = false
    }
}
