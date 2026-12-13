import QtQuick
import "../controls"
import qs

PageShell {
    title: "General"
    subtitle: "Core applications and session behavior."

    Text {
        text: "Applications"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    TextFieldRow {
        width: parent.width
        label: "Terminal"
        value: Settings.terminal
        placeholder: "kitty"
        onEdited: (value) => Settings.set("terminal", value)
    }

    TextFieldRow {
        width: parent.width
        label: "Browser"
        value: Settings.browser
        placeholder: "firefox"
        onEdited: (value) => Settings.set("browser", value)
    }

    TextFieldRow {
        width: parent.width
        label: "File manager"
        value: Settings.fileManager
        placeholder: "thunar"
        onEdited: (value) => Settings.set("fileManager", value)
    }

    Text {
        text: "Gaming"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    ToggleRow {
        width: parent.width
        label: "Automatic gaming mode"
        description: "Reduce sampling and motion while a matching fullscreen game is focused"
        checked: Settings.gamingAuto
        onToggled: (value) => Settings.set("gamingAuto", value)
    }

    TextFieldRow {
        width: parent.width
        label: "Gaming classes"
        value: (Settings.gamingClasses || []).join(",")
        placeholder: "steam_app_.*,gamescope"
        onEdited: (value) => {
            const list = value.split(",").map((entry) => {
                return entry.trim();
            }).filter((entry) => {
                return entry.length > 0;
            });
            Settings.set("gamingClasses", list);
        }
    }

    Text {
        text: "Clock"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    ToggleRow {
        width: parent.width
        label: "24-hour time"
        description: "Use a 24-hour clock in the bar and widgets"
        checked: Settings.clock24h
        onToggled: (value) => Settings.set("clock24h", value)
    }

    Text {
        text: "Session"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    ToggleRow {
        width: parent.width
        label: "Lock after idle"
        description: "Lock the session after the configured idle period"
        checked: Settings.idleLockEnabled
        onToggled: (value) => Settings.set("idleLockEnabled", value)
    }

    TextFieldRow {
        width: parent.width
        label: "Idle timeout (seconds)"
        value: String(Settings.idleLockSeconds)
        placeholder: "300"
        onEdited: (value) => {
            const seconds = parseInt(value);
            if (!isNaN(seconds) && seconds >= 30)
                Settings.set("idleLockSeconds", seconds);
        }
    }

    Text {
        text: "Onyx stores settings in ~/.config/onyx/shell.json. Changes apply immediately."
        width: parent.width
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
