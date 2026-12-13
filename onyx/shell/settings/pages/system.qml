import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../controls"
import qs

PageShell {
    id: root
    title: "System"
    subtitle: "Monitors, backend status and diagnostics."

    readonly property var monitors: Hyprland.monitors.values || []

    Text {
        text: "Monitors"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: root.monitors

        Rectangle {
            width: parent.width
            height: Theme.dp(58)
            radius: Theme.radius
            color: Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border

            Row {
                anchors.fill: parent
                anchors.margins: Theme.dp(10)
                spacing: Theme.dp(10)

                Rectangle {
                    width: Theme.dp(38)
                    height: Theme.dp(28)
                    radius: Theme.radiusSmall
                    color: Theme.surfaceHigh
                    border.width: 1
                    border.color: Theme.border
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.dp(60)
                    spacing: 1

                    Text {
                        text: modelData.name + (modelData.focused ? " · focused" : "")
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(11)
                    }

                    Text {
                        text: modelData.width + "×" + modelData.height + " @ " + Math.round(modelData.lastIpcObject && modelData.lastIpcObject.refreshRate ? modelData.lastIpcObject.refreshRate : 0) + " Hz · scale " + modelData.scale
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(9)
                    }
                }
            }
        }
    }

    Text {
        text: "Backend"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Rectangle {
        width: parent.width
        height: Theme.dp(64)
        radius: Theme.radius
        color: Theme.surfaceAlt
        border.width: 1
        border.color: Theme.border

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(10)
            spacing: 2

            Text {
                text: Backend.connected ? "Connected to onyx-core" : "Backend unavailable"
                color: Backend.connected ? Theme.success : Theme.danger
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(11)
            }

            Text {
                text: Backend.socketPath
                color: Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(8)
                elide: Text.ElideRight
                width: parent.width
            }

            Text {
                text: Backend.lastError !== "" ? Backend.lastError : "Version " + (Backend.version || "unknown")
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(8)
                elide: Text.ElideRight
                width: parent.width
            }
        }
    }

    ActionRow {
        width: parent.width
        label: "Reload backend settings"
        description: "Ask onyx-core to re-read its configuration"
        buttonText: "Reload"
        onClicked: Backend.reload()
    }

    ActionRow {
        width: parent.width
        label: "Run diagnostics"
        description: "Check backend, session and optional tools in a terminal"
        buttonText: "Doctor"
        onClicked: Quickshell.execDetached(["kitty", "--title", "ONYX diagnostics", "onyx-doctor"])
    }

    Text {
        text: "Capabilities"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Flow {
        width: parent.width
        spacing: Theme.dp(6)

        Repeater {
            model: Object.keys(Backend.capabilities || {})

            Rectangle {
                width: capabilityText.implicitWidth + Theme.dp(14)
                height: Theme.dp(24)
                radius: Theme.radiusSmall
                color: Backend.capabilities[modelData] ? Theme.accentSoft : Theme.surfaceAlt
                border.width: 1
                border.color: Backend.capabilities[modelData] ? Theme.accentBorder : Theme.border

                Text {
                    id: capabilityText
                    anchors.centerIn: parent
                    text: modelData
                    color: Backend.capabilities[modelData] ? Theme.accent : Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
            }
        }
    }

    Text {
        width: parent.width
        text: "Host: " + (Backend.system.host.hostname || "unknown") + " · " + (Backend.system.host.kernel || "") + " · " + (Backend.system.host.cpu_model || "")
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
