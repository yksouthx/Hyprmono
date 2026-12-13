import QtQuick
import "../components"
import qs

Item {
    id: bar

    property var hostWindow: null

    anchors.fill: parent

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

    PanelSurface {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: centerRow.implicitWidth + Theme.dp(28)
        height: bar.height + Theme.dp(6)
        radius: Theme.radiusLarge
        fill: Theme.panel

        Row {
            id: centerRow
            anchors.centerIn: parent
            spacing: Theme.dp(6)

            Repeater {
                model: Onyx.modulesFor("center")
                ModuleHost {
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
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
