import QtQuick
import Quickshell
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "clock"

    implicitWidth: Theme.dp(150)
    implicitHeight: Theme.barHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Row {
            anchors.centerIn: parent
            spacing: Theme.dp(7)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm AP")
                color: Theme.fg
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Medium
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "ddd d MMM")
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
            }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Onyx.toggleDashboard()
    }
}
