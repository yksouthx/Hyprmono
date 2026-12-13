import Quickshell
import QtQuick
import Quickshell.Hyprland
import "../controls"
import qs

PageShell {
    id: root

    title: "Gaming Mode"
    subtitle: "Detect games and reduce shell and compositor overhead automatically."

    ToggleRow {
        width: parent.width
        label: "Automatic Gaming Mode"
        description: "Enter gaming mode while a matching class is fullscreen"
        checked: Settings.gamingAuto
        onToggled: (value) => Settings.set("gamingAuto", value)
    }

    InfoRow {
        width: parent.width
        label: "Current state"
        value: Onyx.gamingActive ? "active" : "inactive"
        warning: Onyx.gamingActive
    }

    InfoRow {
        width: parent.width
        label: "Focused window"
        value: Onyx.activeClass || "none"
    }

    Text {
        text: "Window classes"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    TextFieldRow {
        width: parent.width
        label: "Patterns"
        value: (Settings.gamingClasses || []).join(", ")
        placeholder: "steam_app_.*, gamescope, ^(cs2|dota2)$"
        onEdited: (value) => Settings.setGamingClasses(value)
    }

    Text {
        width: parent.width
        text: "Patterns are regular expressions matched case-insensitively against the Hyprland window class. Gaming Mode disables animations and blur, and slows backend sampling; it never terminates applications."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    ActionRow {
        width: parent.width
        label: "Test current focus"
        description: Onyx.activeClass ? ("Class: " + Onyx.activeClass) : "No focused window"
        buttonText: "Refresh"
        onClicked: {
            Hyprland.refreshToplevels();
            Hyprland.refreshMonitors();
        }
    }
}
