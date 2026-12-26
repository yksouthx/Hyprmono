import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/onyx/cava.conf"
    property int holds: 0
    property var levels: []
    property bool running: false
    property string lastError: ""

    readonly property bool active: root.holds > 0 && Settings.cavaEnabled && !Onyx.gamingActive && !Onyx.minimalProfile && Backend.has("cava")

    function hold() {
        root.holds++;
    }

    function release() {
        root.holds = Math.max(0, root.holds - 1);
    }

    onActiveChanged: {
        if (root.active) {
            root.levels = [];
            cava.running = true;
        } else {
            cava.running = false;
            root.levels = [];
        }
    }

    Process {
        id: cava

        command: ["cava", "-p", root.configPath]
        running: false
        onRunningChanged: root.running = cava.running
        onExited: {
            root.running = false;
            if (root.active)
                restart.restart();
        }

        stderr: SplitParser {
            onRead: (line) => {
                if (line.trim().length > 0)
                    root.lastError = line.trim();
            }
        }

        stdout: SplitParser {
            onRead: (line) => {
                const raw = line.trim();
                if (raw.length === 0)
                    return ;

                const parts = raw.split(";");
                const out = [];
                for (const part of parts) {
                    if (part.length === 0)
                        continue;
                    out.push(Math.max(0, Math.min(1, (parseInt(part) || 0) / 100)));
                }
                if (out.length > 0)
                    root.levels = out;
            }
        }
    }

    Timer {
        id: restart

        interval: 1500
        onTriggered: {
            if (root.active)
                cava.running = true;
        }
    }
}
