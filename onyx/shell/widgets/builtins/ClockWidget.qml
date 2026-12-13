import QtQuick
import Quickshell
import qs

Item {
    anchors.fill: parent

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.dp(2)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm AP")
            color: Theme.fg
            font.family: Theme.displayFont
            font.pixelSize: Theme.fs(38)
            font.weight: Font.Light
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(11)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "ONYX"
            color: Theme.accent
            font.family: Theme.monoFont
            font.pixelSize: Theme.fs(8)
            font.letterSpacing: 2
        }
    }
}
