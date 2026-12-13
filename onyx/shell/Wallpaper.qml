import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    readonly property var gallery: Backend.wallpapers || []
    readonly property string current: Settings.wallpaperPath || ""
    readonly property var profiles: Settings.wallpaperProfiles || ({})
    readonly property var history: Settings.wallpaperHistory || []
    readonly property var perMonitor: Settings.wallpaperPerMonitor || ({})

    Connections {
        target: Backend

        function onCoreSettingsChanged() {
            const path = Backend.coreSettings && Backend.coreSettings.general
                ? Backend.coreSettings.general.wallpaper : "";
            if (path && path !== Settings.wallpaperPath)
                Settings.wallpaperPath = path;
        }

        function onWallpapersChanged() {
            if (!Settings.wallpaperPath && root.gallery.length > 0)
                root.set(root.gallery[0]);
        }
    }

    function set(path, monitor) {
        if (!path)
            return ;

        Settings.setWallpaper(path, monitor);
    }

    function next() {
        if (root.gallery.length === 0)
            return ;

        let index = root.gallery.indexOf(root.current);
        index = index < 0 ? 0 : (index + 1) % root.gallery.length;
        root.set(root.gallery[index]);
    }

    function previous() {
        if (root.gallery.length === 0)
            return ;

        let index = root.gallery.indexOf(root.current);
        index = index < 0 ? 0 : (index - 1 + root.gallery.length) % root.gallery.length;
        root.set(root.gallery[index]);
    }

    function random() {
        if (root.gallery.length === 0)
            return ;

        root.set(root.gallery[Math.floor(Math.random() * root.gallery.length)]);
    }

    function name(path) {
        const parts = String(path || "").split("/");
        return parts[parts.length - 1] || path;
    }

    function saveProfile(name) {
        if (!name)
            return ;

        let map = Object.assign({}, root.profiles);
        map[name] = root.current;
        Settings.set("wallpaperProfiles", map);
    }

    function applyProfile(name) {
        if (root.profiles[name])
            root.set(root.profiles[name]);
    }

    function removeProfile(name) {
        let map = Object.assign({}, root.profiles);
        delete map[name];
        Settings.set("wallpaperProfiles", map);
    }

    function setSchedule(minutes) {
        const value = Math.max(0, Math.min(1440, Number(minutes) || 0));
        Settings.set("wallpaperScheduleMinutes", value);
    }

    function refresh() {
        Backend.action("rescan-wallpapers", null, null, null);
    }
}
