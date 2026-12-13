import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Networking
import qs

pragma Singleton

Singleton {
    id: root

    readonly property var registry: [
        { "type": "clock", "name": "Clock", "description": "Time, date and day progress.", "w": 300, "h": 160, "heavy": false, "gaming": true },
        { "type": "calendar", "name": "Calendar", "description": "Month grid with today marked.", "w": 300, "h": 220, "heavy": false, "gaming": false },
        { "type": "weather", "name": "Weather", "description": "Current conditions from a configured location.", "w": 300, "h": 150, "heavy": true, "gaming": false },
        { "type": "system", "name": "System", "description": "CPU, memory, temperature and uptime.", "w": 300, "h": 190, "heavy": false, "gaming": true },
        { "type": "audio", "name": "Audio", "description": "Output volume and mute.", "w": 320, "h": 170, "heavy": false, "gaming": true },
        { "type": "network", "name": "Network", "description": "Wi-Fi and wired state.", "w": 300, "h": 150, "heavy": false, "gaming": true },
        { "type": "battery", "name": "Battery", "description": "Charge and remaining time.", "w": 300, "h": 150, "heavy": false, "gaming": true },
        { "type": "media", "name": "Media", "description": "Now playing with transport controls.", "w": 320, "h": 190, "heavy": true, "gaming": true },
        { "type": "notes", "name": "Notes", "description": "A small persistent scratchpad.", "w": 300, "h": 200, "heavy": false, "gaming": false },
        { "type": "launcher", "name": "Applications", "description": "Pinned applications.", "w": 300, "h": 200, "heavy": false, "gaming": true },
        { "type": "workspaces", "name": "Workspaces", "description": "Hyprland workspace overview.", "w": 300, "h": 130, "heavy": false, "gaming": true },
        { "type": "tray", "name": "Tray", "description": "Status notifier items.", "w": 300, "h": 140, "heavy": false, "gaming": true }
    ]

    readonly property var defaultLayout: [
        { "id": "clock-default", "type": "clock", "x": 24, "y": 24, "w": 300, "h": 160, "options": ({}) },
        { "id": "system-default", "type": "system", "x": 24, "y": 196, "w": 300, "h": 190, "options": ({}) },
        { "id": "media-default", "type": "media", "x": 340, "y": 24, "w": 320, "h": 190, "options": ({}) },
        { "id": "calendar-default", "type": "calendar", "x": 340, "y": 226, "w": 300, "h": 220, "options": ({}) },
        { "id": "launcher-default", "type": "launcher", "x": 676, "y": 24, "w": 300, "h": 200, "options": ({}) },
        { "id": "battery-default", "type": "battery", "x": 676, "y": 236, "w": 300, "h": 150, "options": ({}) },
        { "id": "network-default", "type": "network", "x": 24, "y": 398, "w": 300, "h": 150, "options": ({}) },
        { "id": "audio-default", "type": "audio", "x": 340, "y": 458, "w": 320, "h": 170, "options": ({}) },
        { "id": "workspaces-default", "type": "workspaces", "x": 676, "y": 398, "w": 300, "h": 130, "options": ({}) },
        { "id": "tray-default", "type": "tray", "x": 676, "y": 540, "w": 300, "h": 140, "options": ({}) }
    ]

    readonly property string activeLayoutName: Settings.widgetActiveLayout || "default"
    readonly property var activeLayout: {
        const layouts = Settings.widgetLayouts || ({});
        return layouts[root.activeLayoutName] !== undefined ? layouts[root.activeLayoutName] : root.defaultLayout;
    }
    readonly property var layoutNames: Object.keys(Settings.widgetLayouts || ({}))
    readonly property bool enabled: Settings.widgetsEnabled === true || Onyx.editWidgets

    function definition(type) {
        for (const entry of root.registry) {
            if (entry.type === type)
                return entry;
        }
        return root.registry[0];
    }

    function shouldRender(widget) {
        if (!widget || !root.enabled || widget.enabled === false)
            return false;
        if (Settings.widgetHideFullscreen && Onyx.fullscreenActive && !Settings.widgetEditMode)
            return false;

        const definition = root.definition(widget.type);
        if (Onyx.gamingActive && !definition.gaming)
            return false;
        if (widget.type === "battery" && !(UPower.displayDevice && UPower.displayDevice.isLaptopBattery === true))
            return false;
        if (widget.type === "media" && (Mpris.players.values || []).length === 0)
            return false;
        if (widget.type === "tray" && (SystemTray.items.values || []).length === 0)
            return false;
        if (widget.type === "network" && (Networking.devices.values || []).length === 0)
            return false;
        return true;
    }

    function nextId(type) {
        let index = 1;
        const existing = root.activeLayout.map((widget) => {
            return widget.id;
        });
        while (existing.indexOf(type + "-" + index) !== -1)
            index++;
        return type + "-" + index;
    }

    function setWidgets(list) {
        let layouts = Object.assign({}, Settings.widgetLayouts || ({}));
        layouts[root.activeLayoutName] = list;
        Settings.set("widgetLayouts", layouts);
    }

    function add(type, x, y) {
        const definition = root.definition(type);
        const list = root.activeLayout.slice();
        list.push({
            "id": root.nextId(type),
            "type": type,
            "x": Math.round(x || 48),
            "y": Math.round(y || 48),
            "w": definition.w,
            "h": definition.h,
            "options": ({})
        });
        root.setWidgets(list);
        return list[list.length - 1].id;
    }

    function toggle(id) {
        root.setWidgets(root.activeLayout.map((widget) => {
            if (widget.id !== id)
                return widget;
            return Object.assign({}, widget, { "enabled": widget.enabled === false });
        }));
    }

    function remove(id) {
        root.setWidgets(root.activeLayout.filter((widget) => {
            return widget.id !== id;
        }));
    }

    function move(id, x, y) {
        root.setWidgets(root.activeLayout.map((widget) => {
            if (widget.id !== id)
                return widget;
            return Object.assign({}, widget, { "x": Math.max(0, Math.round(x)), "y": Math.max(0, Math.round(y)) });
        }));
    }

    function resize(id, width, height) {
        root.setWidgets(root.activeLayout.map((widget) => {
            if (widget.id !== id)
                return widget;
            return Object.assign({}, widget, {
                "w": Math.max(180, Math.round(width)),
                "h": Math.max(110, Math.round(height))
            });
        }));
    }

    function setOption(id, key, value) {
        root.setWidgets(root.activeLayout.map((widget) => {
            if (widget.id !== id)
                return widget;
            const options = Object.assign({}, widget.options || ({}));
            options[key] = value;
            return Object.assign({}, widget, { "options": options });
        }));
    }

    function saveLayout(name) {
        if (!name)
            return ;

        let layouts = Object.assign({}, Settings.widgetLayouts || ({}));
        layouts[name] = root.activeLayout;
        Settings.set("widgetLayouts", layouts);
        Settings.set("widgetActiveLayout", name);
    }

    function loadLayout(name) {
        if ((Settings.widgetLayouts || ({}))[name])
            Settings.set("widgetActiveLayout", name);
    }

    function deleteLayout(name) {
        if (name === "default")
            return ;

        let layouts = Object.assign({}, Settings.widgetLayouts || ({}));
        delete layouts[name];
        Settings.set("widgetLayouts", layouts);
        if (Settings.widgetActiveLayout === name)
            Settings.set("widgetActiveLayout", "default");
    }

    function newLayout(name) {
        if (!name)
            return ;

        let layouts = Object.assign({}, Settings.widgetLayouts || ({}));
        layouts[name] = [];
        Settings.set("widgetLayouts", layouts);
        Settings.set("widgetActiveLayout", name);
    }

    function dashboardDefinitions() {
        return (Settings.dashboardWidgets || []).map((type) => {
            return root.definition(type);
        });
    }

    function componentPath(type) {
        const names = {
            "clock": "ClockWidget.qml",
            "system": "SystemWidget.qml",
            "audio": "AudioWidget.qml",
            "network": "NetworkWidget.qml",
            "battery": "BatteryWidget.qml",
            "media": "MediaWidget.qml",
            "weather": "WeatherWidget.qml",
            "notes": "NotesWidget.qml",
            "launcher": "LauncherWidget.qml",
            "calendar": "CalendarWidget.qml",
            "workspaces": "WorkspaceWidget.qml",
            "tray": "TrayWidget.qml"
        };
        return "builtins/" + (names[type] || names["clock"]);
    }
}
