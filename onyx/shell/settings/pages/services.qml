import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    id: root

    title: "Services"
    subtitle: "The onyx-core backend and its detected capabilities."

    InfoRow {
        width: parent.width
        label: "Backend"
        value: Backend.connected ? "connected" : "unavailable"
        warning: !Backend.connected
    }

    InfoRow {
        width: parent.width
        label: "Version"
        value: Backend.version || "unknown"
    }

    InfoRow {
        width: parent.width
        label: "Socket"
        value: Backend.socketPath
    }

    InfoRow {
        width: parent.width
        label: "Startup"
        value: "Hyprland exec-once"
    }

    InfoRow {
        width: parent.width
        label: "Update checks"
        value: Backend.updates && Backend.updates.supported
            ? Backend.updates.manager + " · " + (Backend.updates.packages ? Backend.updates.packages.length : 0) + " available"
            : (Backend.updates ? "unsupported" : "not checked")
    }

    InfoRow {
        width: parent.width
        label: "Last error"
        value: Backend.lastError || "none"
        warning: Backend.lastError !== ""
    }

    ActionRow {
        width: parent.width
        label: "Reload backend configuration"
        description: "Re-read shell and backend settings from disk"
        buttonText: "Reload"
        onClicked: Backend.reload()
    }

    Text {
        text: "Detected capabilities"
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
                width: capability.implicitWidth + Theme.dp(14)
                height: Theme.dp(24)
                radius: Theme.radiusSmall
                color: Backend.capabilities[modelData] ? Theme.accentSoft : Theme.surfaceAlt
                border.width: 1
                border.color: Backend.capabilities[modelData] ? Theme.accentBorder : Theme.border

                Text {
                    id: capability
                    anchors.centerIn: parent
                    text: modelData
                    color: Backend.capabilities[modelData] ? Theme.accent : Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
            }
        }
    }
}
