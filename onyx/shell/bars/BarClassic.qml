import QtQuick
import "../components"
import qs

PanelSurface {
    id: bar

    property var hostWindow: null

    anchors.fill: parent
    radius: Theme.radiusSmall
    fill: Theme.panel

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.dp(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(4)

        Repeater {
            model: Onyx.modulesFor("left")

            ModuleHost {
                moduleKey: modelData
                hostWindow: bar.hostWindow
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(4)

        Repeater {
            model: Onyx.modulesFor("center")

            ModuleHost {
                moduleKey: modelData
                hostWindow: bar.hostWindow
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.dp(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(4)

        Repeater {
            model: Onyx.modulesFor("right")

            ModuleHost {
                moduleKey: modelData
                hostWindow: bar.hostWindow
            }
        }
    }
}
