import QtQuick
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "active-window"

    implicitWidth: Theme.dp(220)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Row {
            anchors.centerIn: parent
            spacing: Theme.dp(6)
            width: parent.width - Theme.dp(12)

            Rectangle {
                width: Theme.dp(6)
                height: Theme.dp(6)
                radius: 3
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                width: parent.width - Theme.dp(16)
                text: Onyx.activeTitle || "Desktop"
                color: Onyx.activeTitle ? Theme.fg : Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(11)
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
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
