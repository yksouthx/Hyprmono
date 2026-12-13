import QtQuick
import "../controls"
import qs

PageShell {
    title: "Launcher"
    subtitle: "Search, pinned applications and command modes."

    SliderRow {
        width: parent.width
        label: "Launcher width"
        value: Settings.launcherWidth
        from: 520
        to: 1000
        suffix: "px"
        onMoved: (value) => Settings.set("launcherWidth", Math.round(value))
    }

    SliderRow {
        width: parent.width
        label: "Maximum results"
        value: Settings.launcherMaxResults
        from: 4
        to: 16
        suffix: ""
        onMoved: (value) => Settings.set("launcherMaxResults", Math.round(value))
    }

    Text {
        text: "Pinned applications"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Text {
        width: parent.width
        text: "Pinned entries use desktop IDs. Open the launcher, search an application, and its ID is stored in history when launched."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    TextFieldRow {
        width: parent.width
        label: "Pinned IDs"
        value: (Settings.launcherPinned || []).join(",")
        placeholder: "firefox,org.gnome.Nautilus"
        onEdited: (value) => {
            const list = value.split(",").map((entry) => {
                return entry.trim();
            }).filter((entry) => {
                return entry.length > 0;
            }).map((entry) => {
                return entry.indexOf("app:") === 0 ? entry : "app:" + entry;
            });
            Settings.set("launcherPinned", list);
        }
    }

    ActionRow {
        width: parent.width
        label: "Clear history"
        description: "Remove recently launched entries"
        buttonText: "Clear"
        onClicked: Settings.set("launcherHistory", [])
    }

    ActionRow {
        width: parent.width
        label: "Open launcher"
        description: "Test the current configuration"
        buttonText: "Open"
        onClicked: Onyx.toggleLauncher()
    }

    Text {
        width: parent.width
        text: "Prefixes:  =  calculator    >  shell command    :  emoji    /  wallpaper"
        color: Theme.muted
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
