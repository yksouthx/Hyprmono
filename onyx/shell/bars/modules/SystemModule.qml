import QtQuick
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "system"

    readonly property real cpu: Backend.system.cpu.total_percent || 0
    readonly property real ram: Backend.system.memory.percent || 0
    readonly property real temp: Backend.system.temperature_c === null ? -1 : Backend.system.temperature_c

    implicitWidth: Theme.dp(112)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Column {
            anchors.centerIn: parent
            spacing: 1

            Row {
                spacing: Theme.dp(4)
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
                    font.pixelSize: Theme.fs(9)
                }
            }

            Row {
                spacing: Theme.dp(4)
                Text {
                    text: "RAM"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
                Text {
                    text: Math.round(root.ram) + "%"
                    color: root.ram > 85 ? Theme.danger : Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(9)
                }
                Text {
                    visible: root.temp >= 0
                    text: Math.round(root.temp) + "°"
                    color: root.temp > 80 ? Theme.danger : Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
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
