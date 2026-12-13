import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "updates"

    readonly property var report: Backend.updates
    readonly property int count: root.report && root.report.packages ? root.report.packages.length : 0
    readonly property bool supported: root.report ? root.report.supported === true : true

    implicitWidth: Theme.dp(42)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse || Onyx.settingsPage === "updates" ? Theme.hover : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.dp(17)
            opacity: root.count > 0 ? 1 : 0.62
            source: Quickshell.iconPath(
                Backend.updateBusy ? "view-refresh-symbolic"
                    : (root.count > 0 ? "software-update-available-symbolic" : "software-update-none-symbolic"),
                "software-update-available"
            )
        }

        Rectangle {
            visible: root.count > 0
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Theme.dp(2)
            anchors.rightMargin: Theme.dp(2)
            width: Math.max(Theme.dp(14), countText.implicitWidth + Theme.dp(6))
            height: Theme.dp(14)
            radius: height / 2
            color: Theme.accent

            Text {
                id: countText
                anchors.centerIn: parent
                text: root.count > 99 ? "99+" : String(root.count)
                color: Theme.onAccent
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
        onClicked: Onyx.openSettings("updates")
    }
}
