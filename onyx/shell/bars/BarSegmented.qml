import QtQuick
import "../components"
import qs

Item {
    id: bar

    property var hostWindow: null

    anchors.fill: parent

    PanelSurface {
        id: leftSegment

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: leftRow.implicitWidth + Theme.dp(18)
        height: parent.height
        radius: Theme.radiusSmall
        fill: Theme.panel

        Row {
            id: leftRow
            anchors.centerIn: parent
            spacing: Theme.dp(4)

            Repeater {
                model: Onyx.modulesFor("left")
                ModuleHost {
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    PanelSurface {
        id: centerSegment

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: centerRow.implicitWidth + Theme.dp(18)
        height: parent.height
        radius: Theme.radiusSmall
        fill: Theme.panel

        Row {
            id: centerRow
            anchors.centerIn: parent
            spacing: Theme.dp(4)

            Repeater {
                model: Onyx.modulesFor("center")
                ModuleHost {
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    PanelSurface {
        id: rightSegment

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: rightRow.implicitWidth + Theme.dp(18)
        height: parent.height
        radius: Theme.radiusSmall
        fill: Theme.panel

        Row {
            id: rightRow
            anchors.centerIn: parent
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
}
