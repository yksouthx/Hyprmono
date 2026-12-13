import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../controls"
import qs

PageShell {
    id: root

    readonly property var monitors: Hyprland.monitors.values || []

    title: "Displays"
    subtitle: "Connected outputs reported by Hyprland."

    Repeater {
        model: root.monitors

        Rectangle {
            width: parent.width
            height: Theme.dp(66)
            radius: Theme.radius
            color: Theme.surfaceAlt
            border.width: 1
            border.color: modelData.focused ? Theme.accentBorder : Theme.border

            Row {
                anchors.fill: parent
                anchors.margins: Theme.dp(11)
                spacing: Theme.dp(10)

                Rectangle {
                    width: Theme.dp(42)
                    height: Theme.dp(30)
                    radius: Theme.radiusSmall
                    color: Theme.surfaceHigh
                    border.width: 1
                    border.color: Theme.border
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: modelData.name + (modelData.focused ? " · focused" : "")
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(11)
                    }

                    Text {
                        text: modelData.width + "×" + modelData.height
                            + " @ " + Math.round(modelData.lastIpcObject && modelData.lastIpcObject.refreshRate ? modelData.lastIpcObject.refreshRate : 0) + " Hz"
                            + " · scale " + modelData.scale
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(9)
                    }
                }
            }
        }
    }

    ToggleRow {
        width: parent.width
        label: "Show the top bar on all displays"
        description: "Use one ONYX bar per connected monitor"
        checked: Settings.barShowOnAllMonitors
        onToggled: (value) => Settings.set("barShowOnAllMonitors", value)
    }

    ActionRow {
        width: parent.width
        label: "Reload Hyprland configuration"
        description: "Apply monitor and compositor changes from onyx/config/hypr"
        buttonText: "Reload"
        onClicked: Quickshell.execDetached(["hyprctl", "reload"])
    }

    ActionRow {
        width: parent.width
        label: "Open monitor configuration"
        description: "Edit the Hyprland monitor module in your text editor"
        buttonText: "Open"
        onClicked: Backend.action("open", null, "editor", null)
    }

    Text {
        width: parent.width
        text: "ONYX reads monitor geometry from Hyprland. Edit monitors.lua or custom/overrides.lua for persistent rules; this page never writes compositor configuration automatically."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
