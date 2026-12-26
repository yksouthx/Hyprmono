import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
pragma Singleton

Singleton {
    id: root

    property string panel: ""
    property bool editWidgets: false
    onEditWidgetsChanged: {
        if (Settings.widgetEditMode !== root.editWidgets)
            Settings.set("widgetEditMode", root.editWidgets);
    }
    property bool lockRequested: false
    property bool firstRun: Settings.firstRun
    property string settingsPage: Settings.settingsPage || "general"

    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var activeIpc: root.activeToplevel ? root.activeToplevel.lastIpcObject : null
    readonly property bool fullscreenActive: root.activeIpc ? (root.activeIpc.fullscreen || 0) > 0 : false
    readonly property string activeClass: root.activeIpc && root.activeIpc.class ? root.activeIpc.class : ""
    readonly property string activeTitle: root.activeToplevel && root.activeToplevel.title ? root.activeToplevel.title : ""
    readonly property bool gamingActive: Settings.gamingAuto && root.fullscreenActive && root.isGame(root.activeClass)
    readonly property string effectiveMode: root.gamingActive ? "gaming" : Settings.mode
    // The Minimal profile (profiles.tsv) trades effects for resources: no
    // compositor animations or blur, no audio visualizer. Gaming implies the
    // same while a game is focused, so effectiveMode never reports both.
    readonly property bool minimalProfile: root.effectiveMode === "minimal"
    readonly property bool reducedMotion: root.effectiveMode === "gaming" || root.minimalProfile || !Settings.animations

    readonly property var zoneLeft: ["launcher", "workspaces", "active-window"]
    readonly property var zoneCenter: ["dynamic-island"]
    readonly property var zoneRight: ["media", "updates", "clock", "system", "tray", "notifications", "network", "bluetooth", "audio", "battery", "control-center", "dashboard", "settings", "power"]

    Connections {
        target: Settings
        function onWidgetEditModeChanged() {
            if (root.editWidgets !== Settings.widgetEditMode)
                root.editWidgets = Settings.widgetEditMode;
        }
    }

    Component.onCompleted: {
        root.editWidgets = Settings.widgetEditMode;
        Backend.action("gaming-active", null, root.gamingActive ? "true" : "false", null);
    }

    onGamingActiveChanged: Backend.action("gaming-active", null, root.gamingActive ? "true" : "false", null)

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    Timer {
        id: refreshTimer

        interval: 80
        onTriggered: {
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
            Hyprland.refreshMonitors();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["fullscreen", "activewindowv2", "openwindow", "closewindow", "workspace", "focusedmon"].indexOf(event.name) !== -1)
                refreshTimer.restart();

        }
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            refreshTimer.restart();
        }
    }

    function openPanel(name) {
        root.panel = name;
        if (name !== "settings")
            root.editWidgets = false;
    }

    function closePanels() {
        root.panel = "";
        root.editWidgets = false;
    }

    function togglePanel(name) {
        if (root.panel === name)
            root.closePanels();
        else
            root.openPanel(name);
    }

    function openSettings(page) {
        const pages = ["general", "appearance", "themes", "wallpaper", "bar", "dynamic-island", "widgets", "notifications", "control-center", "audio", "network", "bluetooth", "displays", "performance", "gaming", "startup", "services", "updates", "grub", "system", "profiles", "transfer", "backup", "weather", "launcher", "advanced"];
        root.settingsPage = pages.indexOf(page) !== -1 ? page : "general";
        Settings.set("settingsPage", root.settingsPage);
        root.openPanel("settings");
    }

    function toggleSettings() {
        if (root.panel === "settings")
            root.closePanels();
        else
            root.openSettings(root.settingsPage);
    }

    function toggleLauncher() {
        root.togglePanel("launcher");
    }

    function toggleNotifications() {
        root.togglePanel("notifications");
    }

    function toggleControlCenter() {
        root.togglePanel("control");
    }

    function toggleDashboard() {
        root.togglePanel("dashboard");
    }

    function lock() {
        root.closePanels();
        root.lockRequested = true;
    }

    function unlock() {
        root.lockRequested = false;
    }

    function setMode(mode) {
        Settings.setMode(mode);
    }

    function power(action) {
        Backend.action("power", null, action, null);
    }

    function isGame(className) {
        if (!className)
            return false;

        const patterns = Settings.gamingClasses || [];
        for (const pattern of patterns) {
            try {
                if (new RegExp(pattern, "i").test(className))
                    return true;
            } catch (error) {
            }
        }
        return false;
    }

    function moduleGroup(key) {
        if (root.zoneLeft.indexOf(key) !== -1)
            return "left";
        if (root.zoneCenter.indexOf(key) !== -1)
            return "center";
        return "right";
    }

    function modulesFor(zone) {
        return (Settings.barModules || []).filter((key) => {
            return root.moduleGroup(key) === zone;
        });
    }

    function moduleSource(key) {
        const map = {
            "launcher": "modules/LauncherModule.qml",
            "workspaces": "modules/WorkspacesModule.qml",
            "active-window": "modules/ActiveWindowModule.qml",
            "media": "modules/MediaModule.qml",
            "dynamic-island": "modules/DynamicIslandModule.qml",
            "system": "modules/SystemModule.qml",
            "tray": "modules/TrayModule.qml",
            "notifications": "modules/NotificationsModule.qml",
            "updates": "modules/UpdatesModule.qml",
            "network": "modules/NetworkModule.qml",
            "bluetooth": "modules/BluetoothModule.qml",
            "audio": "modules/AudioModule.qml",
            "battery": "modules/BatteryModule.qml",
            "clock": "modules/ClockModule.qml",
            "control-center": "modules/ControlCenterModule.qml",
            "dashboard": "modules/DashboardModule.qml",
            "settings": "modules/SettingsModule.qml",
            "power": "modules/PowerModule.qml",
            "spacer": "modules/SpacerModule.qml"
        };
        return map[key] || "modules/SpacerModule.qml";
    }

    function moduleWidth(key) {
        switch (key) {
        case "launcher":
            return Theme.dp(38);
        case "workspaces":
            return Math.max(Theme.dp(120), Math.min(Theme.dp(420), 32 * (Hyprland.workspaces.values.length || 6)));
        case "active-window":
            return Theme.dp(220);
        case "media":
            return Theme.dp(230);
        case "dynamic-island":
            return Math.max(Theme.dp(180), Math.min(Theme.dp(420), Settings.islandWidth));
        case "system":
            return Theme.dp(112);
        case "tray":
            return Theme.dp(84);
        case "notifications":
            return Theme.dp(42);
        case "updates":
            return Theme.dp(42);
        case "network":
            return Theme.dp(42);
        case "bluetooth":
            return Theme.dp(42);
        case "audio":
            return Theme.dp(86);
        case "battery":
            return Theme.dp(58);
        case "clock":
            return Theme.dp(150);
        case "control-center":
            return Theme.dp(42);
        case "dashboard":
            return Theme.dp(42);
        case "settings":
            return Theme.dp(42);
        case "power":
            return Theme.dp(42);
        default:
            return Theme.dp(8);
        }
    }

    function workspaceList(monitor) {
        const all = Hyprland.workspaces.values || [];
        if (!monitor)
            return all;

        return all.filter((workspace) => {
            return workspace.monitor && workspace.monitor.name === monitor.name;
        });
    }

    function focusedMonitor() {
        return Hyprland.focusedMonitor;
    }

    function monitorName(screen) {
        const monitor = Hyprland.monitorFor(screen);
        return monitor ? monitor.name : "";
    }

    function isFocused(screen) {
        const monitor = Hyprland.monitorFor(screen);
        const focused = Hyprland.focusedMonitor;
        return !monitor || !focused || monitor.name === focused.name;
    }

    function focusedScreen() {
        const focused = Hyprland.focusedMonitor;
        if (!focused)
            return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;

        for (const screen of Quickshell.screens) {
            const monitor = Hyprland.monitorFor(screen);
            if (monitor && monitor.name === focused.name)
                return screen;
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }
}
