import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    property var entries: []
    property string lastError: ""
    readonly property bool available: Backend.has("cliphist") && Backend.has("wl_copy")

    function refresh() {
        if (!root.available)
            return ;

        list.running = true;
    }

    function copy(id) {
        if (!/^[0-9]+$/.test(String(id)))
            return ;

        copyProcess.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "onyx", String(id)];
        copyProcess.running = true;
    }

    function clear() {
        if (!root.available)
            return ;

        clearProcess.running = true;
        root.entries = [];
    }

    Process {
        id: watcher

        command: ["wl-paste", "--watch", "cliphist", "store"]
        running: root.available && Settings.clipboardEnabled === true
        onExited: {
            if (root.available && Settings.clipboardEnabled === true)
                watchRetry.restart();
        }
    }

    Timer {
        id: watchRetry

        interval: 3000
        onTriggered: watcher.running = true
    }

    Process {
        id: list

        command: ["cliphist", "list"]
        running: false
        onExited: (code) => {
            if (code !== 0)
                root.lastError = "cliphist list failed";
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const out = [];
                for (const line of lines) {
                    if (!line)
                        continue;
                    const tab = line.indexOf("\t");
                    if (tab < 0)
                        continue;
                    out.push({
                        "id": line.substring(0, tab),
                        "preview": line.substring(tab + 1).replace(/\s+/g, " ").trim()
                    });
                }
                root.entries = out.slice(0, 80);
            }
        }
    }

    Process {
        id: copyProcess

        running: false
    }

    Process {
        id: clearProcess

        command: ["cliphist", "wipe"]
        running: false
    }
}
