import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var workspaces: Hyprland.workspaces.values || []

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)

        Text {
            text: "Workspaces"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Flow {
            width: parent.width
            spacing: Theme.dp(6)

            Repeater {
                model: root.workspaces

                Rectangle {
                    readonly property bool active: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id

                    width: Theme.dp(38)
                    height: Theme.dp(32)
                    radius: Theme.radiusSmall
                    color: active ? Theme.accent : (hover.containsMouse ? Theme.hover : Theme.surfaceAlt)
                    border.width: 1
                    border.color: active ? Theme.accent : Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: modelData.name || modelData.id
                        color: parent.active ? Theme.onAccent : Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(10)
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch("workspace " + modelData.id)
                    }
                }
            }
        }

        Text {
            text: Onyx.activeTitle || "No active window"
            width: parent.width
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            elide: Text.ElideRight
        }
    }
}
