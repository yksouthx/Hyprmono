import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "notifications"

    implicitWidth: Theme.dp(42)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse || Onyx.panel === "notifications" ? Theme.hover : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.dp(17)
            source: Quickshell.iconPath(Notifications.dnd ? "notifications-disabled-symbolic" : "notifications-symbolic", "notifications")
        }

        Rectangle {
            visible: Notifications.count > 0
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Theme.dp(2)
            anchors.rightMargin: Theme.dp(2)
            width: Math.max(Theme.dp(14), countText.implicitWidth + Theme.dp(6))
            height: Theme.dp(14)
            radius: height / 2
            color: Notifications.dnd ? Theme.muted : Theme.accent

            Text {
                id: countText
                anchors.centerIn: parent
                text: Notifications.count > 99 ? "99+" : String(Notifications.count)
                color: Notifications.dnd ? Theme.bg : Theme.onAccent
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(8)
                font.weight: Font.DemiBold
            }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Onyx.toggleNotifications()
    }
}
