import QtQuick
import Quickshell
import Quickshell.Io
import qs

ShellRoot {
    id: root

    Component.onCompleted: Onyx.openSettings(Settings.settingsPage || "general")

    SettingsWindow {
        screen: Onyx.focusedScreen()
        standalone: true
    }

    IpcHandler {
        target: "onyx-settings"

        function close(): void {
            Onyx.closePanels();
            Qt.quit();
        }
    }
}
