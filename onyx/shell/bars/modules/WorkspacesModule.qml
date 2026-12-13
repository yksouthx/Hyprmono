import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "workspaces"

    readonly property var workspaces: {
        const monitor = root.hostWindow ? Onyx.monitorName(root.hostWindow.screen) : "";
        const all = Hyprland.workspaces.values || [];
        const filtered = all.filter((workspace) => {
            return !monitor || (workspace.monitor && workspace.monitor.name === monitor);
        });
        return filtered.length > 0 ? filtered : all;
    }

    implicitWidth: Math.max(Theme.dp(120), Math.min(Theme.dp(440), 34 * Math.max(1, workspaces.length)))
    implicitHeight: Theme.barHeight

    Row {
        anchors.centerIn: parent
        spacing: Theme.dp(3)

        Repeater {
            model: root.workspaces

            Rectangle {
                readonly property bool active: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                readonly property bool urgent: modelData.urgent === true

                width: Theme.dp(28)
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: active ? Theme.accent : (urgent ? Theme.withAlpha(Theme.danger, 0.24) : (hover.containsMouse ? Theme.hover : "transparent"))
                border.width: active ? 0 : 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: modelData.name || modelData.id
                    color: active ? Theme.onAccent : Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.Medium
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
}
