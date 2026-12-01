// HyprMono desktop shell — Quickshell 0.3.2+
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property bool launcherOpen: false
    property bool settingsOpen: false
    // The Lua bridge owns the authoritative occupancy decision after startup.
    // This reactive default prevents a flash of widgets on an occupied workspace.
    property bool widgetsVisible: Hyprland.focusedWorkspace
        ? Hyprland.focusedWorkspace.toplevels.count === 0
        : true
    property string barStyle: "capsule"

    IpcHandler {
        target: "hyprmono"

        function toggleLauncher(): void {
            root.launcherOpen = !root.launcherOpen;
            root.settingsOpen = false;
        }

        function showLauncher(): void {
            root.launcherOpen = true;
            root.settingsOpen = false;
        }

        function toggleSettings(): void {
            root.settingsOpen = !root.settingsOpen;
            root.launcherOpen = false;
        }

        function showSettings(): void {
            root.settingsOpen = true;
            root.launcherOpen = false;
        }

        function setWidgetsVisible(visible: bool): void {
            root.widgetsVisible = visible;
        }

        function toggleWidgets(): void {
            root.widgetsVisible = !root.widgetsVisible;
        }
    }

    Bar {
        styleName: root.barStyle
    }

    DesktopWidgets {
        enabled: root.widgetsVisible
    }

    Launcher {
        visible: root.launcherOpen
        onDismissed: root.launcherOpen = false
    }

    Settings {
        visible: root.settingsOpen
        barStyle: root.barStyle
        widgetsEnabled: root.widgetsVisible
        onBarStyleSelected: style => root.barStyle = style
        onWidgetsEnabledSelected: enabled => root.widgetsVisible = enabled
        onDismissed: root.settingsOpen = false
    }
}
