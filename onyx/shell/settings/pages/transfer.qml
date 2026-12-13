import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    id: root

    property string targetPath: (Quickshell.env("HOME") || "") + "/onyx-config.json"
    property string error: ""

    title: "Import & export"
    subtitle: "Move complete shell configuration between ONYX installations."

    InfoRow {
        width: parent.width
        label: "Source"
        value: Settings.path
    }

    TextFieldRow {
        width: parent.width
        label: "File path"
        value: root.targetPath
        placeholder: "/path/to/onyx-config.json"
        onEdited: (value) => root.targetPath = value.trim()
    }

    ActionRow {
        width: parent.width
        label: "Export configuration"
        description: "Write the current shell.json to the selected path"
        buttonText: "Export"
        onClicked: {
            if (root.targetPath.length === 0) {
                root.error = "Choose an export path.";
                return ;
            }
            root.error = "";
            Settings.exportTo(root.targetPath);
        }
    }

    ActionRow {
        width: parent.width
        danger: true
        label: "Import configuration"
        description: "Replace the current shell.json from the selected path"
        buttonText: "Import"
        onClicked: {
            if (root.targetPath.length === 0) {
                root.error = "Choose an import path.";
                return ;
            }
            root.error = "";
            Settings.importFrom(root.targetPath);
        }
    }

    Text {
        width: parent.width
        visible: root.error !== ""
        text: root.error
        color: Theme.danger
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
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
        text: "Imports are validated by the shell after the file is replaced. Keep a backup before importing a configuration from another machine."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
