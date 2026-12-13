import QtQuick
import "../components"
import qs

Item {
    id: bar

    property var hostWindow: null

    anchors.fill: parent

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(6)

        Repeater {
            model: Onyx.modulesFor("left")

            PanelSurface {
                visible: leftModule.implicitWidth > 0
                width: visible ? leftModule.implicitWidth + Theme.dp(14) : 0
                height: bar.height
                radius: Theme.radius
                fill: Theme.panel

                ModuleHost {
                    id: leftModule
                    anchors.centerIn: parent
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(6)

        Repeater {
            model: Onyx.modulesFor("center")

            PanelSurface {
                visible: centerModule.implicitWidth > 0
                width: visible ? centerModule.implicitWidth + Theme.dp(14) : 0
                height: bar.height
                radius: Theme.radius
                fill: Theme.panel

                ModuleHost {
                    id: centerModule
                    anchors.centerIn: parent
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.dp(6)

        Repeater {
            model: Onyx.modulesFor("right")

            PanelSurface {
                visible: rightModule.implicitWidth > 0
                width: visible ? rightModule.implicitWidth + Theme.dp(14) : 0
                height: bar.height
                radius: Theme.radius
                fill: Theme.panel

                ModuleHost {
                    id: rightModule
                    anchors.centerIn: parent
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }
}
