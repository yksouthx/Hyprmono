import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "dashboard"

    implicitWidth: Theme.dp(42)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse || Onyx.panel === "dashboard" ? Theme.hover : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.dp(17)
            source: Quickshell.iconPath("view-grid-symbolic", "view-grid")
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
