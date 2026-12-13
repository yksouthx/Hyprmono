import QtQuick
import "../components"
import qs

Item {
    id: bar

    property var hostWindow: null

    anchors.fill: parent
    readonly property var minimalModules: ["clock", "notifications", "control-center"]

    PanelSurface {
        anchors.centerIn: parent
        width: minimalRow.implicitWidth + Theme.dp(24)
        height: bar.height
        radius: Theme.radius
        fill: Theme.panel

        Row {
            id: minimalRow
            anchors.centerIn: parent
            spacing: Theme.dp(8)

            Repeater {
                model: bar.minimalModules
                ModuleHost {
                    moduleKey: modelData
                    hostWindow: bar.hostWindow
                }
            }
        }
    }
}
