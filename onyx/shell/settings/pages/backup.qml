import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    id: root

    title: "Backup & restore"
    subtitle: "Keep a local snapshot of shell configuration."

    InfoRow {
        width: parent.width
        label: "Configuration"
        value: Settings.path
    }

    ActionRow {
        width: parent.width
        label: "Create configuration backup"
        description: "Copy shell.json to a timestamped .bak file next to it"
        buttonText: "Back up"
        onClicked: Settings.backup()
    }

    ActionRow {
        width: parent.width
        danger: true
        label: "Restore latest backup"
        description: "Replace shell.json with the newest .bak file"
        buttonText: "Restore"
        onClicked: Settings.restoreLatest()
    }

    ActionRow {
        width: parent.width
        label: "Open configuration folder"
        description: "Inspect shell.json, profiles and TOML configuration"
        buttonText: "Open"
        onClicked: Quickshell.execDetached(["xdg-open", Settings.configDir])
    }

    Text {
        width: parent.width
        visible: Settings.lastError !== ""
        text: Settings.lastError
        color: Theme.danger
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        width: parent.width
        text: "ONYX never restores automatically. The latest backup must be chosen explicitly. A missing .bak file leaves the current configuration untouched."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
