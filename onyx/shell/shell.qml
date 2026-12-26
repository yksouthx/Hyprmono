//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "bars"
import "launcher"
import "notifications"
import "control-center"
import "dashboard"
import "widgets"
import "settings"
import "setup"

ShellRoot {
    id: root

    property bool startupRan: false
    property string notifiedUpdateStamp: ""

    Variants {
        model: Settings.barShowOnAllMonitors
            ? Quickshell.screens
            : (Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : [])

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Launcher {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        NotificationCenter {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        NotificationPopup {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        ControlCenter {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Dashboard {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        WidgetCanvas {
            required property var modelData
            screen: modelData
        }
    }

    SettingsWindow {
        screen: Onyx.focusedScreen()
    }

    SetupWizard {
        screen: Onyx.focusedScreen()
    }

    Variants {
        model: Quickshell.screens

        IslandMenu {
            required property var modelData
            screen: modelData
        }
    }

    WlSessionLock {
        id: sessionLock

        locked: Onyx.lockRequested
        LockSurface {
        }
    }

    IdleMonitor {
        timeout: Math.max(30, Settings.idleLockSeconds || 300)
        enabled: Settings.idleLockEnabled === true
        onIsIdleChanged: {
            if (isIdle && Settings.idleLockEnabled === true)
                Onyx.lock();
        }
    }

    IpcHandler {
        target: "onyx"

        function toggle(panel: string): void {
            Onyx.togglePanel(panel);
        }

        function open(panel: string): void {
            Onyx.openPanel(panel);
        }

        function close(): void {
            Onyx.closePanels();
        }

        function lock(): void {
            Onyx.lock();
        }

        function settings(page: string): void {
            Onyx.openSettings(page);
        }

        function launcher(): void {
            Onyx.toggleLauncher();
        }

        function notifications(): void {
            Onyx.toggleNotifications();
        }

        function control(): void {
            Onyx.toggleControlCenter();
        }

        function dashboard(): void {
            Onyx.toggleDashboard();
        }

        function mode(mode: string): void {
            Onyx.setMode(mode);
        }

        function theme(name: string): void {
            Settings.setTheme(name);
        }

        function wallpaper(path: string): void {
            Wallpaper.set(path, "");
        }

        function power(action: string): void {
            Onyx.power(action);
        }

        function reload(): void {
            Backend.reload();
        }

        function widgets(): void {
            Onyx.openPanel("dashboard");
            Onyx.editWidgets = !Onyx.editWidgets;
        }

        function gaming(value: string): void {
            Settings.set("gamingAuto", value === "true");
        }

        function dnd(value: string): void {
            Notifications.setDnd(value === "true");
        }

        function notify(summary: string, body: string): void {
            Quickshell.execDetached(["notify-send", "-a", "Onyx", summary, body]);
        }
    }

    function applyCompositorSettings() {
        const gaming = Onyx.gamingActive || Settings.mode === "gaming";
        const reduced = gaming || Onyx.minimalProfile;
        const animations = Settings.animations && !reduced;
        Quickshell.execDetached(["hyprctl", "keyword", "animations:enabled", animations ? "true" : "false"]);
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:blur:enabled", Settings.blur && !reduced ? "true" : "false"]);
    }

    Connections {
        target: Settings
        function onBlurChanged() {
            root.applyCompositorSettings();
        }
        function onAnimationsChanged() {
            root.applyCompositorSettings();
        }
        function onModeChanged() {
            root.applyCompositorSettings();
        }
    }

    Connections {
        target: Onyx
        function onGamingActiveChanged() {
            root.applyCompositorSettings();
        }
    }

    Connections {
        target: Settings
        function onLoadedChanged() {
            if (Settings.loaded)
                root.runStartupApps();
        }
    }

    Connections {
        target: Backend
        function onUpdatesChanged() {
            root.notifyUpdates();
        }
    }

    Timer {
        interval: 1200
        running: true
        repeat: false
        onTriggered: {
            root.applyCompositorSettings();
            root.runStartupApps();
        }
    }

    function notifyUpdates() {
        const report = Backend.updates;
        const count = report && report.packages ? report.packages.length : 0;
        if (!report || count === 0 || report.supported !== true)
            return ;
        const stamp = String(report.checked_at || "");
        if (stamp === "" || stamp === root.notifiedUpdateStamp)
            return ;
        root.notifiedUpdateStamp = stamp;
        if (Notifications.silenced)
            return ;
        const summary = count === 1 ? "1 update available" : count + " updates available";
        let body = count === 1 ? report.packages[0].name : report.packages.slice(0, 3).map((item) => {
            return item.name;
        }).join(", ");
        if (count > 3)
            body += " +" + (count - 3) + " more";
        if (report.restart_required)
            body += " · restart required after install";
        Quickshell.execDetached([
            "notify-send", "-a", "ONYX", "-u", "low",
            "-h", "string:x-canonical-private-synchronous:onyx-updates",
            summary, body
        ]);
    }

    function runStartupApps() {
        if (root.startupRan || !Settings.loaded)
            return ;
        root.startupRan = true;
        for (const command of Settings.startupApps || []) {
            if (command && command.trim().length > 0)
                Quickshell.execDetached(["sh", "-c", command]);
        }
    }
}
