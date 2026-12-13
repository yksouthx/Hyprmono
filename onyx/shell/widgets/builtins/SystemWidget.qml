import QtQuick
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var system: Backend.system
    readonly property real cpu: system.cpu.total_percent || 0
    readonly property real ram: system.memory.percent || 0
    readonly property real temp: system.temperature_c === null ? -1 : system.temperature_c
    readonly property int uptime: system.uptime_secs || 0

    Column {
        anchors.fill: parent
        spacing: Theme.dp(9)

        Text {
            text: "System"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width
            spacing: Theme.dp(8)

            Column {
                width: (parent.width - Theme.dp(8)) / 2
                spacing: 2

                Text {
                    text: "CPU"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    text: Math.round(root.cpu) + "%"
                    color: root.cpu > 80 ? Theme.warning : Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(20)
                }
            }

            Column {
                width: (parent.width - Theme.dp(8)) / 2
                spacing: 2

                Text {
                    text: "Memory"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    text: Math.round(root.ram) + "%"
                    color: root.ram > 85 ? Theme.danger : Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(20)
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.dp(4)
            radius: height / 2
            color: Theme.surfaceHigh

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.cpu / 100))
                height: parent.height
                radius: height / 2
                color: root.cpu > 80 ? Theme.warning : Theme.accent
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.dp(4)
            radius: height / 2
            color: Theme.surfaceHigh

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.ram / 100))
                height: parent.height
                radius: height / 2
                color: root.ram > 85 ? Theme.danger : Theme.accent
            }
        }

        Row {
            width: parent.width
            spacing: Theme.dp(8)

            Text {
                text: root.temp >= 0 ? Math.round(root.temp) + "°C" : "—"
                color: Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(9)
            }

            Text {
                text: Math.floor(root.uptime / 3600) + "h " + Math.floor((root.uptime % 3600) / 60) + "m"
                color: Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(9)
            }
        }
    }
}
