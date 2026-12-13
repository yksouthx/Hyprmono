import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property string socketPath: Quickshell.env("ONYX_SOCKET")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/onyx/backend.sock")
    property bool connected: false
    property string lastError: ""
    property string version: ""
    property var capabilities: ({})
    property var coreSettings: ({})
    property var wallpapers: []
    property var weather: null
    property var updates: null
    property bool updateBusy: false
    property var inspect: ({})
    property var grub: ({})
    property var profiles: []
    property var pending: []
    property int reconnectAttempts: 0
    property bool weatherRequested: false

    readonly property var emptySystem: ({
        "timestamp_ms": 0,
        "uptime_secs": 0,
        "process_count": 0,
        "cpu": { "total_percent": 0, "cores": [], "model": "", "logical_cores": 0 },
        "memory": { "total_kib": 0, "used_kib": 0, "available_kib": 0, "percent": 0, "swap_total_kib": 0, "swap_used_kib": 0, "swap_percent": 0 },
        "load": { "one": 0, "five": 0, "fifteen": 0, "runnable": 0, "threads": 0 },
        "temperature_c": null,
        "battery": null,
        "network": { "rx_bytes_per_sec": 0, "tx_bytes_per_sec": 0, "interfaces": [] },
        "disk": { "read_bytes_per_sec": 0, "write_bytes_per_sec": 0, "root_total_bytes": 0, "root_free_bytes": 0, "root_used_percent": 0, "home_total_bytes": 0, "home_free_bytes": 0, "home_used_percent": 0 },
        "gpu": null,
        "host": { "hostname": "", "kernel": "", "desktop": "Onyx", "session_type": "wayland", "cpu_model": "", "logical_cores": 0, "total_memory_kib": 0 }
    })
    property var system: root.emptySystem

    Socket {
        id: socket

        path: root.socketPath
        connected: true
        onConnectedChanged: {
            root.connected = socket.connected;
            if (socket.connected) {
                root.reconnectAttempts = 0;
                root.lastError = "";
                root.send({ "type": "subscribe", "events": ["system", "settings", "wallpapers"] });
                const queued = root.pending;
                root.pending = [];
                for (const message of queued)
                    root.send(message);
            } else {
                root.updateBusy = false;
                retry.restart();
            }
        }
        onError: {
            root.lastError = "backend unavailable";
            root.updateBusy = false;
            retry.restart();
        }

        parser: SplitParser {
            onRead: (line) => {
                if (line.trim().length > 0)
                    root.handle(line);
            }
        }
    }

    Timer {
        id: retry

        interval: 2000
        onTriggered: {
            if (!root.connected) {
                root.reconnectAttempts++;
                socket.connected = true;
            }
        }
    }

    Timer {
        interval: 1400
        running: true
        repeat: false
        onTriggered: {
            if (!root.connected) {
                Quickshell.execDetached(["sh", "-c", "if command -v onyx-core >/dev/null 2>&1; then exec onyx-core daemon; elif [ -x \"$HOME/.local/bin/onyx-core\" ]; then exec \"$HOME/.local/bin/onyx-core\" daemon; fi"]);
            }
        }
    }

    function send(message) {
        if (!socket.connected) {
            if (root.pending.length < 32)
                root.pending.push(message);
            return ;
        }
        socket.write(JSON.stringify(message) + "\n");
        socket.flush();
    }

    function request(target) {
        root.send({ "type": "get", "target": target });
    }

    function requestInspect() {
        root.request("inspect");
    }

    function requestGrub() {
        root.request("grub");
    }

    function requestProfiles() {
        root.request("profiles");
    }

    function requestUpdates() {
        root.request("updates");
    }

    function checkUpdates() {
        root.updateBusy = true;
        root.action("update-check", null, null, null);
    }

    function installUpdates() {
        root.updateBusy = true;
        root.action("update-install", null, null, null, true);
    }

    function action(action, path, value, name, confirm) {
        root.send({
            "type": "action",
            "action": action,
            "path": path || null,
            "value": value || null,
            "name": name || null,
            "confirm": confirm === true
        });
    }

    function dispatch(command) {
        root.send({ "type": "dispatch", "command": command });
    }

    function reload() {
        root.action("reload", null, null, null);
    }

    function refreshWeather(location, latitude, longitude) {
        const place = location !== undefined ? location : Settings.weatherLocation;
        const lat = latitude !== undefined ? latitude : Settings.weatherLatitude;
        const lon = longitude !== undefined ? longitude : Settings.weatherLongitude;
        root.action(
            "weather-refresh",
            place || "",
            lat ? String(lat) : null,
            lon ? String(lon) : null
        );
    }

    function handle(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (error) {
            root.lastError = "invalid backend response";
            return ;
        }
        if (message.type === "snapshot") {
            root.version = message.data.version || "";
            root.capabilities = message.data.capabilities || ({});
            root.coreSettings = message.data.settings || ({});
            root.system = message.data.system || root.emptySystem;
            root.wallpapers = message.data.wallpapers || [];
            root.weather = message.data.weather || null;
            root.updates = message.data.updates || null;
            const configured = (Settings.weatherLocation || "").length > 0
                || (Math.abs(Settings.weatherLatitude) > 0.0001 && Math.abs(Settings.weatherLongitude) > 0.0001);
            if (!root.weather && configured && !root.weatherRequested) {
                root.weatherRequested = true;
                root.refreshWeather();
            }
        } else if (message.type === "system") {
            root.system = message.data;
        } else if (message.type === "settings") {
            root.coreSettings = message.data;
        } else if (message.type === "wallpapers") {
            root.wallpapers = message.data || [];
        } else if (message.type === "weather") {
            root.weather = message.data || null;
        } else if (message.type === "updates") {
            root.updates = message.data || null;
        } else if (message.type === "capabilities") {
            root.capabilities = message.data || ({});
        } else if (message.type === "inspect") {
            root.inspect = message.data || ({});
        } else if (message.type === "grub") {
            root.grub = message.data || ({});
        } else if (message.type === "profiles") {
            root.profiles = message.data || [];
        } else if (message.type === "action") {
            if (message.action === "update-check" || message.action === "update-install")
                root.updateBusy = false;
            if (!message.ok)
                root.lastError = message.message || "action failed";
        } else if (message.type === "error") {
            root.updateBusy = false;
            root.lastError = message.message || "backend error";
        }
    }

    function has(name) {
        return root.capabilities[name] === true;
    }

    function formatBytes(value) {
        let number = Math.max(0, Number(value) || 0);
        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        let unit = 0;
        while (number >= 1024 && unit < units.length - 1) {
            number /= 1024;
            unit++;
        }
        return number.toFixed(1) + " " + units[unit];
    }

    function formatUptime(seconds) {
        const value = Math.max(0, Number(seconds) || 0);
        const days = Math.floor(value / 86400);
        const hours = Math.floor((value % 86400) / 3600);
        const minutes = Math.floor((value % 3600) / 60);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }
}
