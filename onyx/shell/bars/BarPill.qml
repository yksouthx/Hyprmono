import QtQuick
import "../components"
import qs

Item {
    id: bar

    property var hostWindow: null
    readonly property int capsuleHeight: Math.max(Theme.dp(24), bar.height - Theme.barInset * 2)

    anchors.fill: parent

    PanelSurface {
        id: leftDock

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: leftRow.implicitWidth + Theme.barInset * 3
        height: bar.capsuleHeight
        radius: height / 2
        visible: leftRow.implicitWidth > 0

        Row {
            id: leftRow

            anchors.centerIn: parent
            spacing: Theme.dp(2)

            Repeater {
                model: Onyx.modulesFor("left")

                ModuleHost {
                    width: implicitWidth
                    height: bar.capsuleHeight
                    visible: width > 0
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    PanelSurface {
        id: rightDock

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: rightRow.implicitWidth + Theme.barInset * 3
        height: bar.capsuleHeight
        radius: height / 2
        visible: rightRow.implicitWidth > 0

        Row {
            id: rightRow

            anchors.centerIn: parent
            spacing: Theme.dp(2)

            Repeater {
                model: Onyx.modulesFor("right")

                ModuleHost {
                    width: implicitWidth
                    height: bar.capsuleHeight
                    visible: width > 0
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }

    Item {
        id: centerSlot

        anchors.centerIn: parent
        width: centerHost.implicitWidth
        height: bar.capsuleHeight
        visible: width > 0

        ModuleHost {
            id: centerHost

            width: implicitWidth
            height: parent.height
            moduleKey: "dynamic-island"
            hostWindow: bar.hostWindow
        }
    }
}
