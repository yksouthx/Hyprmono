import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    title: "Advanced"
    subtitle: "Configuration files, backups and recovery."

    Text {
        text: "Configuration"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Text {
        width: parent.width
        text: "Settings file: " + (Settings.path || "~/.config/onyx/shell.json")
        color: Theme.fg
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    ActionRow {
        width: parent.width
        label: "Backup settings"
        description: "Create a timestamped copy next to the settings file"
        buttonText: "Backup"
        onClicked: Settings.backup()
    }

    ActionRow {
        width: parent.width
        label: "Open configuration folder"
        description: "Show settings and profiles in the file manager"
        buttonText: "Open"
        onClicked: Quickshell.execDetached(["xdg-open", (Settings.path || "").replace(/\/[^/]+$/, "")])
    }

    TextFieldRow {
        id: exportPath
        width: parent.width
        label: "Export path"
        placeholder: "/tmp/onyx-shell.json"
    }

    Row {
        width: parent.width
        spacing: Theme.dp(6)

        Rectangle {
            width: (parent.width - Theme.dp(6)) / 2
            height: Theme.dp(32)
            radius: Theme.radiusSmall
            color: exportHover.containsMouse ? Theme.hover : Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: "Export"
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
            }

            MouseArea {
                id: exportHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Settings.exportTo(exportPath.text)
            }
        }

        Rectangle {
            width: (parent.width - Theme.dp(6)) / 2
            height: Theme.dp(32)
            radius: Theme.radiusSmall
            color: importHover.containsMouse ? Theme.hover : Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: "Import"
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
            }

            MouseArea {
                id: importHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Settings.importFrom(exportPath.text)
            }
        }
    }

    Text {
        text: "Recovery"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    ActionRow {
        width: parent.width
        label: "Reload from disk"
        description: "Discard unsaved changes and re-read the settings file"
        buttonText: "Reload"
        onClicked: Settings.reload()
    }

    ActionRow {
        width: parent.width
        label: "Reset all settings"
        description: "Restore defaults. Back up first if you need the current values."
        buttonText: "Reset"
        danger: true
        onClicked: Settings.reset()
    }

    Text {
        width: parent.width
        text: "Hyprland Lua modules live in ~/.config/hypr/onyx, with personal overrides in ~/.config/hypr/onyx/custom/overrides.lua. Backend configuration lives in ~/.config/onyx/backend.toml. Both are plain text and safe to edit manually."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
