import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "bluetooth"

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: root.adapter ? root.adapter.enabled : false

    implicitWidth: root.adapter ? Theme.dp(42) : 0
    implicitHeight: Theme.barHeight
    visible: root.adapter !== null

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.dp(17)
            source: Quickshell.iconPath(root.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic", "bluetooth")
            opacity: root.enabled ? 1 : 0.45
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.adapter)
                root.adapter.enabled = !root.adapter.enabled;
        }
    }
}
