import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/onyx"
    readonly property string path: root.configDir + "/shell.json"
    readonly property string profilesDir: root.configDir + "/profiles"
    property bool loaded: false
    property bool loading: false
    property bool saving: false
    property string lastError: ""

    readonly property var defaults: ({
        "barLayout": "pill",
        "barPosition": "top",
        "barHeight": 40,
        "barGap": 6,
        "barModules": ["launcher", "workspaces", "active-window", "system", "updates", "tray", "notifications", "network", "audio", "battery", "clock", "control-center", "dynamic-island"],
        "barShowOnAllMonitors": true,
        "barAutoHide": false,
        "barMargin": 8,
        "theme": "obsidian",
        "accent": "",
        "mode": "balanced",
        "uiScale": 1.0,
        "fontScale": 1.0,
        "cornerRadius": 16,
        "animations": true,
        "animationSpeed": 1.0,
        "blur": true,
        "opacity": 0.94,
        "launcherWidth": 720,
        "launcherMaxResults": 8,
        "launcherHistory": [],
        "launcherPinned": [],
        "launcherCategories": [],
        "terminal": "kitty",
        "browser": "firefox",
        "fileManager": "thunar",
        "clock24h": true,
        "notificationsDnd": false,
        "notificationsTimeout": 6,
        "notificationsPosition": "top-right",
        "notificationsMaxHistory": 60,
        "notificationsGrouping": true,
        "notificationsDndFullscreen": true,
        "notificationsMutedApps": [],
        "clipboardEnabled": true,
        "controlCenterTiles": ["wifi", "bluetooth", "dnd", "gaming", "widgets", "settings"],
        "wallpaperPath": "",
        "wallpaperProfiles": ({}),
        "wallpaperHistory": [],
        "wallpaperScheduleMinutes": 0,
        "wallpaperPerMonitor": ({}),
        "widgetsEnabled": true,
        "widgetOnTop": false,
        "widgetHideFullscreen": true,
        "widgetEditMode": false,
        "widgetActiveLayout": "default",
        "widgetLayouts": ({
            "default": [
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
        }),
        "dashboardWidgets": ["clock", "calendar", "weather", "system", "media", "audio", "network", "battery"],
        "weatherLatitude": 0.0,
        "weatherLongitude": 0.0,
        "weatherLocation": "",
        "cavaEnabled": true,
        "cavaBars": 24,
        "gamingAuto": true,
        "gamingClasses": ["steam_app_.*", "gamescope", "^(cs2|dota2|hl2_linux)$"],
        "settingsPage": "general",
        "islandEnabled": true,
        "islandShowMedia": true,
        "islandShowProfile": true,
        "islandWidth": 252,
        "sampleIntervalMs": 1000,
        "startupApps": [],
        "idleLockEnabled": true,
        "idleLockSeconds": 300,
        "notes": "",
        "firstRun": true
    })

    FileView {
        id: file

        path: root.path
        watchChanges: true
        preload: true
        blockLoading: true
        onFileChanged: {
            if (!root.loading && !root.saving)
                root.reload();
        }
        onLoadedChanged: {
            if (file.loaded) {
                root.loaded = true;
                root.loading = false;
            }
        }
        onSaved: root.saving = false
        onSaveFailed: (error) => {
            root.saving = false;
            root.lastError = "could not save settings: " + error;
        }
        onLoadFailed: (error) => {
            root.loading = false;
            root.lastError = "could not load settings: " + error;
        }
        onAdapterUpdated: {
            if (!root.loading)
                saveTimer.restart();
        }

        JsonAdapter {
            id: adapter

            property string barLayout: "pill"
            property string barPosition: "top"
            property int barHeight: 40
            property int barGap: 6
            property list<string> barModules: root.defaults.barModules
            property bool barShowOnAllMonitors: true
            property bool barAutoHide: false
            property int barMargin: 8
            property string theme: "obsidian"
            property string accent: ""
            property string mode: "balanced"
            property real uiScale: 1.0
            property real fontScale: 1.0
            property int cornerRadius: 16
            property bool animations: true
            property real animationSpeed: 1.0
            property bool blur: true
            property real opacity: 0.94
            property int launcherWidth: 720
            property int launcherMaxResults: 8
            property var launcherHistory: []
            property var launcherPinned: []
            property var launcherCategories: []
            property string terminal: "kitty"
            property string browser: "firefox"
            property string fileManager: "thunar"
            property bool clock24h: true
            property bool notificationsDnd: false
            property int notificationsTimeout: 6
            property string notificationsPosition: "top-right"
            property int notificationsMaxHistory: 60
            property bool notificationsGrouping: true
            property bool notificationsDndFullscreen: true
            property var notificationsMutedApps: []
            property bool clipboardEnabled: true
            property var controlCenterTiles: root.defaults.controlCenterTiles
            property string wallpaperPath: ""
            property var wallpaperProfiles: ({})
            property var wallpaperHistory: []
            property int wallpaperScheduleMinutes: 0
            property var wallpaperPerMonitor: ({})
            property bool widgetsEnabled: true
            property bool widgetOnTop: false
            property bool widgetHideFullscreen: true
            property bool widgetEditMode: false
            property string widgetActiveLayout: "default"
            property var widgetLayouts: root.defaults.widgetLayouts
            property var dashboardWidgets: root.defaults.dashboardWidgets
            property real weatherLatitude: 0.0
            property real weatherLongitude: 0.0
            property string weatherLocation: ""
            property bool cavaEnabled: true
            property int cavaBars: 24
            property bool gamingAuto: true
            property var gamingClasses: root.defaults.gamingClasses
            property string settingsPage: "general"
            property bool islandEnabled: true
            property bool islandShowMedia: true
            property bool islandShowProfile: true
            property int islandWidth: 252
            property int sampleIntervalMs: 1000
            property var startupApps: []
            property bool idleLockEnabled: true
            property int idleLockSeconds: 300
            property string notes: ""
            property bool firstRun: true
        }
    }

    property alias barLayout: adapter.barLayout
    property alias barPosition: adapter.barPosition
    property alias barHeight: adapter.barHeight
    property alias barGap: adapter.barGap
    property alias barModules: adapter.barModules
    property alias barShowOnAllMonitors: adapter.barShowOnAllMonitors
    property alias barAutoHide: adapter.barAutoHide
    property alias barMargin: adapter.barMargin
    property alias theme: adapter.theme
    property alias accent: adapter.accent
    property alias mode: adapter.mode
    property alias uiScale: adapter.uiScale
    property alias fontScale: adapter.fontScale
    property alias cornerRadius: adapter.cornerRadius
    property alias animations: adapter.animations
    property alias animationSpeed: adapter.animationSpeed
    property alias blur: adapter.blur
    property alias opacity: adapter.opacity
    property alias launcherWidth: adapter.launcherWidth
    property alias launcherMaxResults: adapter.launcherMaxResults
    property alias launcherHistory: adapter.launcherHistory
    property alias launcherPinned: adapter.launcherPinned
    property alias launcherCategories: adapter.launcherCategories
    property alias terminal: adapter.terminal
    property alias browser: adapter.browser
    property alias fileManager: adapter.fileManager
    property alias clock24h: adapter.clock24h
    property alias notificationsDnd: adapter.notificationsDnd
    property alias notificationsTimeout: adapter.notificationsTimeout
    property alias notificationsPosition: adapter.notificationsPosition
    property alias notificationsMaxHistory: adapter.notificationsMaxHistory
    property alias notificationsGrouping: adapter.notificationsGrouping
    property alias notificationsDndFullscreen: adapter.notificationsDndFullscreen
    property alias notificationsMutedApps: adapter.notificationsMutedApps
    property alias clipboardEnabled: adapter.clipboardEnabled
    property alias controlCenterTiles: adapter.controlCenterTiles
    property alias wallpaperPath: adapter.wallpaperPath
    property alias wallpaperProfiles: adapter.wallpaperProfiles
    property alias wallpaperHistory: adapter.wallpaperHistory
    property alias wallpaperScheduleMinutes: adapter.wallpaperScheduleMinutes
    property alias wallpaperPerMonitor: adapter.wallpaperPerMonitor
    property alias widgetsEnabled: adapter.widgetsEnabled
    property alias widgetOnTop: adapter.widgetOnTop
    property alias widgetHideFullscreen: adapter.widgetHideFullscreen
    property alias widgetEditMode: adapter.widgetEditMode
    property alias widgetActiveLayout: adapter.widgetActiveLayout
    property alias widgetLayouts: adapter.widgetLayouts
    property alias dashboardWidgets: adapter.dashboardWidgets
    property alias weatherLatitude: adapter.weatherLatitude
    property alias weatherLongitude: adapter.weatherLongitude
    property alias weatherLocation: adapter.weatherLocation
    property alias cavaEnabled: adapter.cavaEnabled
    property alias cavaBars: adapter.cavaBars
    property alias gamingAuto: adapter.gamingAuto
    property alias gamingClasses: adapter.gamingClasses
    property alias settingsPage: adapter.settingsPage
    property alias islandEnabled: adapter.islandEnabled
    property alias islandShowMedia: adapter.islandShowMedia
    property alias islandShowProfile: adapter.islandShowProfile
    property alias islandWidth: adapter.islandWidth
    property alias sampleIntervalMs: adapter.sampleIntervalMs
    property alias startupApps: adapter.startupApps
    property alias idleLockEnabled: adapter.idleLockEnabled
    property alias idleLockSeconds: adapter.idleLockSeconds
    property alias notes: adapter.notes
    property alias firstRun: adapter.firstRun

    Connections {
        target: Backend

        function onCoreSettingsChanged() {
            const general = Backend.coreSettings && Backend.coreSettings.general ? Backend.coreSettings.general : null;
            if (!general)
                return ;
            if (general.theme && general.theme !== adapter.theme)
                adapter.theme = general.theme;
            if (general.mode && general.mode !== adapter.mode)
                adapter.mode = general.mode;
            if (general.terminal && general.terminal !== adapter.terminal)
                adapter.terminal = general.terminal;
            if (general.browser && general.browser !== adapter.browser)
                adapter.browser = general.browser;
            if (general.file_manager && general.file_manager !== adapter.fileManager)
                adapter.fileManager = general.file_manager;
        }
    }

    Timer {
        id: saveTimer

        interval: 250
        onTriggered: root.saveNow()
    }

    Timer {
        id: initTimer

        interval: 180
        onTriggered: {
            if (!root.loaded) {
                root.saveNow();
                root.loaded = true;
            }
        }
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", root.configDir, root.profilesDir]);
        initTimer.start();
    }

    function saveNow() {
        if (!file.path || root.saving)
            return ;

        root.saving = true;
        file.writeAdapter();
    }

    function reload() {
        if (!file.path)
            return ;

        root.loading = true;
        file.reload();
    }

    function set(key, value) {
        adapter[key] = value;
        const generalKeys = {
            "terminal": "terminal",
            "browser": "browser",
            "fileManager": "file_manager"
        };
        if (generalKeys[key])
            Backend.action("general-set", generalKeys[key], String(value), null);
        else if (key === "gamingAuto")
            Backend.action("gaming-auto", null, value === true ? "true" : "false", null);
        else if (key === "wallpaperScheduleMinutes")
            Backend.action("wallpaper-schedule", null, String(value), null);
        else if (key === "sampleIntervalMs")
            Backend.action("sample-interval", null, String(Math.round(value)), null);
        saveTimer.restart();
    }

    function get(key) {
        return adapter[key];
    }

    function reset() {
        const d = root.defaults;
        for (const key in d)
            adapter[key] = d[key];
        root.saveNow();
        Backend.action("theme", null, d.theme, null);
        Backend.action("mode", null, d.mode, null);
        Backend.action("gaming-auto", null, d.gamingAuto ? "true" : "false", null);
        Backend.action("general-set", "terminal", String(d.terminal), null);
        Backend.action("general-set", "browser", String(d.browser), null);
        Backend.action("general-set", "file_manager", String(d.fileManager), null);
        Backend.action("wallpaper-schedule", null, String(d.wallpaperScheduleMinutes), null);
    }

    function setTheme(name) {
        adapter.theme = name;
        adapter.accent = "";
        saveTimer.restart();
        Backend.action("theme", null, name, null);
    }

    function setAccent(color) {
        adapter.accent = color;
        saveTimer.restart();
        Backend.action("theme", null, adapter.theme, color);
    }

    function setMode(mode) {
        adapter.mode = mode;
        saveTimer.restart();
        Backend.action("mode", null, mode, null);
    }

    function setWallpaper(path, monitor) {
        adapter.wallpaperPath = path;
        let history = adapter.wallpaperHistory || [];
        history = [path].concat(history.filter((p) => {
            return p !== path;
        })).slice(0, 24);
        adapter.wallpaperHistory = history;
        let perMonitor = Object.assign({}, adapter.wallpaperPerMonitor || ({}));
        if (monitor)
            perMonitor[monitor] = path;
        adapter.wallpaperPerMonitor = perMonitor;
        saveTimer.restart();
        Backend.action("wallpaper", path, null, monitor);
    }

    function addLauncherHistory(value) {
        if (!value)
            return ;

        let history = adapter.launcherHistory || [];
        history = [value].concat(history.filter((v) => {
            return v !== value;
        })).slice(0, 20);
        adapter.launcherHistory = history;
        saveTimer.restart();
    }

    function toggleControlCenterTile(id) {
        let tiles = (adapter.controlCenterTiles || []).slice();
        const index = tiles.indexOf(id);
        if (index === -1)
            tiles.push(id);
        else
            tiles.splice(index, 1);
        adapter.controlCenterTiles = tiles;
        saveTimer.restart();
    }

    function addStartupApp(command) {
        if (!command || command.trim().length === 0)
            return ;
        let apps = (adapter.startupApps || []).slice();
        if (apps.indexOf(command) === -1)
            apps.push(command);
        adapter.startupApps = apps;
        saveTimer.restart();
    }

    function removeStartupApp(command) {
        adapter.startupApps = (adapter.startupApps || []).filter((item) => item !== command);
        saveTimer.restart();
    }

    function setGamingClasses(text) {
        adapter.gamingClasses = String(text || "").split(/[\n,]/).map((value) => value.trim()).filter((value) => value.length > 0);
        saveTimer.restart();
    }

    function toggleBarModule(id) {
        let modules = (adapter.barModules || []).slice();
        const index = modules.indexOf(id);
        if (index === -1)
            modules.push(id);
        else
            modules.splice(index, 1);
        adapter.barModules = modules;
        saveTimer.restart();
    }

    function moveBarModule(id, delta) {
        let modules = (adapter.barModules || []).slice();
        const index = modules.indexOf(id);
        const target = index + delta;
        if (index === -1 || target < 0 || target >= modules.length)
            return ;
        modules.splice(index, 1);
        modules.splice(target, 0, id);
        adapter.barModules = modules;
        saveTimer.restart();
    }

    function isMuted(appName) {
        return (adapter.notificationsMutedApps || []).indexOf(appName) !== -1;
    }

    function toggleMuted(appName) {
        let list = (adapter.notificationsMutedApps || []).slice();
        const index = list.indexOf(appName);
        if (index === -1)
            list.push(appName);
        else
            list.splice(index, 1);
        adapter.notificationsMutedApps = list;
        saveTimer.restart();
    }

    function profileName(name) {
        return String(name || "").trim().replace(/[^A-Za-z0-9._ -]/g, "-").replace(/\.\./g, ".");
    }

    function saveProfile(name) {
        const safeName = root.profileName(name);
        if (!safeName || safeName === "." || safeName === "..")
            return ;

        run(["sh", "-c", "mkdir -p \"$1\" && cp \"$2\" \"$1/$3.json\"", "onyx", root.profilesDir, root.path, safeName]);
    }

    function loadProfile(name) {
        const safeName = root.profileName(name);
        if (!safeName || safeName === "." || safeName === "..")
            return ;

        run(["sh", "-c", "cp \"$1/$2.json\" \"$3\"", "onyx", root.profilesDir, safeName, root.path]);
        importTimer.restart();
    }

    function deleteProfile(name) {
        const safeName = root.profileName(name);
        if (!safeName || safeName === "." || safeName === "..")
            return ;

        run(["sh", "-c", "rm -f \"$1/$2.json\"", "onyx", root.profilesDir, safeName]);
        Backend.requestProfiles();
    }

    function backup() {
        run(["sh", "-c", "cp \"$1\" \"$1.bak-$(date +%Y%m%d-%H%M%S)\"", "onyx", root.path]);
    }

    function restoreLatest() {
        run(["sh", "-c", "latest=$(ls -1t \"$1\".bak-* 2>/dev/null | head -n1); test -n \"$latest\" && cp \"$latest\" \"$1\"", "onyx", root.path]);
        importTimer.restart();
    }

    function exportTo(path) {
        if (!path)
            return ;

        run(["cp", root.path, path]);
    }

    function importFrom(path) {
        if (!path)
            return ;

        run(["cp", path, root.path]);
        importTimer.restart();
    }

    function run(args) {
        fileProcess.command = args;
        fileProcess.running = true;
    }

    Process {
        id: fileProcess

        running: false
        onExited: (code) => {
            if (code !== 0)
                root.lastError = "command failed with exit code " + code;
            else
                root.lastError = "";
        }
    }

    Timer {
        id: importTimer

        interval: 300
        onTriggered: root.reload()
    }
}
