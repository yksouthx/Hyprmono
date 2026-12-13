import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import "../Calculator.js" as Calc
import "../Emoji.js" as Emoji
import qs

PanelWindow {
    id: root

    property string query: ""
    property int selected: 0
    readonly property int resultLimit: Math.max(4, Settings.launcherMaxResults || 8)
    readonly property var results: root.computeResults(root.query)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: Onyx.panel === "launcher" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-launcher"

    onVisibleChanged: {
        if (root.visible) {
            root.query = "";
            root.selected = 0;
            input.text = "";
            input.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim

        MouseArea {
            anchors.fill: parent
            onClicked: Onyx.closePanels()
        }
    }

    PanelSurface {
        id: card

        anchors.centerIn: parent
        width: Math.min(Theme.dp(Settings.launcherWidth || 720), parent.width - Theme.dp(80))
        height: Math.min(Theme.dp(560), parent.height - Theme.dp(120))
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: Theme.dp(2)

        Rectangle {
            id: searchRow

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.dp(64)
            color: "transparent"

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(16)
                anchors.rightMargin: Theme.dp(16)
                spacing: Theme.dp(12)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(34)
                    height: Theme.dp(34)
                    radius: Theme.radiusSmall
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accentBorder

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: Theme.dp(18)
                        source: Quickshell.iconPath("system-search-symbolic", "system-search")
                    }
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.dp(58)
                    height: Theme.dp(34)

                    TextInput {
                        id: input

                        anchors.fill: parent
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.onAccent
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(17)
                        clip: true
                        focus: true
                        onTextChanged: {
                            root.query = text;
                            root.selected = 0;
                        }
                        onAccepted: root.activateSelected()
                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Down) {
                                root.selected = Math.min(root.results.length - 1, root.selected + 1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Up) {
                                root.selected = Math.max(0, root.selected - 1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Escape) {
                                Onyx.closePanels();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_PageDown) {
                                root.selected = Math.min(root.results.length - 1, root.selected + 5);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_PageUp) {
                                root.selected = Math.max(0, root.selected - 5);
                                event.accepted = true;
                            }
                        }
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: input.text.length === 0
                        text: "Search apps,  = calc,  > command,  : emoji,  / wallpaper"
                        color: Theme.textFaint
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(13)
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.border
            }
        }

        ListView {
            id: list

            anchors.top: searchRow.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            clip: true
            model: root.results
            currentIndex: root.selected
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            spacing: Theme.dp(2)

            delegate: Rectangle {
                width: list.width
                height: Theme.dp(58)
                radius: Theme.radiusSmall
                color: ListView.isCurrentItem ? Theme.surfaceHigh : (pointer.containsMouse ? Theme.surfaceAlt : "transparent")
                border.width: ListView.isCurrentItem ? 1 : 0
                border.color: Theme.accentBorder

                Rectangle {
                    visible: ListView.isCurrentItem
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(2)
                    height: Theme.dp(22)
                    radius: 1
                    color: Theme.accent
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.dp(16)
                    anchors.rightMargin: Theme.dp(16)
                    spacing: Theme.dp(12)

                    Rectangle {
                        width: Theme.dp(34)
                        height: Theme.dp(34)
                        radius: Theme.radiusSmall
                        color: ListView.isCurrentItem ? Theme.accentSoft : Theme.surfaceAlt
                        border.width: ListView.isCurrentItem ? 1 : 0
                        border.color: Theme.accentBorder
                        anchors.verticalCenter: parent.verticalCenter

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: Theme.dp(20)
                            source: Quickshell.iconPath(modelData.icon || "application-x-executable", "application-x-executable")
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Theme.dp(54)
                        spacing: 2

                        Text {
                            width: parent.width
                            text: modelData.title
                            color: Theme.fg
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(13)
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: modelData.subtitle || ""
                            color: Theme.muted
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(9)
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selected = index;
                        root.activateSelected();
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.results.length === 0
                text: "No results"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(13)
            }
        }

        Rectangle {
            id: footer

            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.dp(38)
            color: "transparent"

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.border
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Theme.dp(16)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.dp(6)

                KeyCap { label: "↑↓" }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "navigate"
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                KeyCap {
                    anchors.leftMargin: Theme.dp(6)
                    label: "↵"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "open"
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                KeyCap {
                    anchors.leftMargin: Theme.dp(6)
                    label: "Esc"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "close"
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: Theme.dp(16)
                anchors.verticalCenter: parent.verticalCenter
                text: root.results.length + " results"
                color: Theme.textFaint
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(9)
            }
        }
    }

    function computeResults(query) {
        const text = String(query || "").trim();
        if (text.startsWith("="))
            return root.calculatorResults(text.substring(1));

        if (text.startsWith(">"))
            return root.commandResults(text.substring(1));

        if (text.startsWith(":"))
            return root.emojiResults(text.substring(1));

        if (text.startsWith("/"))
            return root.wallpaperResults(text.substring(1));

        if (text.length === 0)
            return root.emptyResults();

        const needle = text.toLowerCase();
        const out = [];
        for (const entry of DesktopEntries.applications.values) {
            if (entry.noDisplay)
                continue;

            const name = String(entry.name || "").toLowerCase();
            const comment = String(entry.comment || "").toLowerCase();
            const generic = String(entry.genericName || "").toLowerCase();
            const keywords = (entry.keywords || []).join(" ").toLowerCase();
            let score = -1;
            if (name === needle)
                score = 0;
            else if (name.startsWith(needle))
                score = 1;
            else if (name.indexOf(needle) !== -1)
                score = 2;
            else if (generic.indexOf(needle) !== -1 || comment.indexOf(needle) !== -1 || keywords.indexOf(needle) !== -1)
                score = 3;
            if (score >= 0) {
                out.push({
                    "score": score,
                    "title": entry.name,
                    "subtitle": entry.comment || entry.genericName || "Application",
                    "icon": entry.icon,
                    "kind": "app",
                    "entry": entry,
                    "id": "app:" + entry.id
                });
            }
        }
        for (const builtin of root.builtins) {
            if (builtin.title.toLowerCase().indexOf(needle) !== -1 || builtin.subtitle.toLowerCase().indexOf(needle) !== -1) {
                out.push({
                    "score": 4,
                    "title": builtin.title,
                    "subtitle": builtin.subtitle,
                    "icon": builtin.icon,
                    "kind": "builtin",
                    "run": builtin.run,
                    "id": "builtin:" + builtin.id
                });
            }
        }
        out.sort((a, b) => {
            if (a.score !== b.score)
                return a.score - b.score;
            return a.title.localeCompare(b.title);
        });
        return out.slice(0, root.resultLimit);
    }

    function emptyResults() {
        const out = [];
        for (const id of (Settings.launcherHistory || []).slice(0, 5)) {
            const result = root.resolve(id);
            if (result)
                out.push(result);
        }
        for (const id of (Settings.launcherPinned || [])) {
            const result = root.resolve(id);
            if (result && !out.some((entry) => {
                return entry.id === result.id;
            }))
                out.push(result);
        }
        if (out.length === 0) {
            for (const builtin of root.builtins.slice(0, 6)) {
                out.push({
                    "title": builtin.title,
                    "subtitle": builtin.subtitle,
                    "icon": builtin.icon,
                    "kind": "builtin",
                    "run": builtin.run,
                    "id": "builtin:" + builtin.id
                });
            }
        }
        return out.slice(0, root.resultLimit);
    }

    function resolve(id) {
        if (!id)
            return null;

        if (id.startsWith("app:")) {
            const entryId = id.substring(4);
            const entry = DesktopEntries.applications.values.find((candidate) => {
                return candidate.id === entryId;
            });
            if (!entry)
                return null;

            return {
                "title": entry.name,
                "subtitle": entry.comment || entry.genericName || "Application",
                "icon": entry.icon,
                "kind": "app",
                "entry": entry,
                "id": id
            };
        }
        if (id.startsWith("builtin:")) {
            const builtinId = id.substring(8);
            const builtin = root.builtins.find((candidate) => {
                return candidate.id === builtinId;
            });
            if (!builtin)
                return null;

            return {
                "title": builtin.title,
                "subtitle": builtin.subtitle,
                "icon": builtin.icon,
                "kind": "builtin",
                "run": builtin.run,
                "id": id
            };
        }
        if (id.startsWith("wallpaper:")) {
            const path = id.substring(10);
            return {
                "title": Wallpaper.name(path),
                "subtitle": "Wallpaper",
                "icon": "image-x-generic",
                "kind": "wallpaper",
                "value": path,
                "id": id
            };
        }
        return null;
    }

    function calculatorResults(expression) {
        const evaluation = Calc.evaluate(expression);
        const text = evaluation.ok === true ? Calc.format(evaluation.value) : "";
        return [{
            "title": text ? expression + " = " + text : "Type an expression",
            "subtitle": text ? "Enter copies the result" : (evaluation.error || "Example: (12 + 8) * 3"),
            "icon": "accessories-calculator",
            "kind": "calc",
            "value": text,
            "id": "calc"
        }];
    }

    function commandResults(command) {
        const text = command.trim();
        return [{
            "title": text.length > 0 ? "Run: " + text : "Type a shell command",
            "subtitle": "Runs with sh -c",
            "icon": "utilities-terminal",
            "kind": "command",
            "value": text,
            "id": "command"
        }];
    }

    function emojiResults(query) {
        return Emoji.search(query).map((entry) => {
            return {
                "title": entry.emoji + "   " + entry.name,
                "subtitle": "Enter copies the emoji",
                "icon": "face-smile",
                "kind": "emoji",
                "value": entry.emoji,
                "id": "emoji:" + entry.emoji
            };
        });
    }

    function wallpaperResults(query) {
        const needle = query.toLowerCase();
        return (Backend.wallpapers || []).filter((path) => {
            return needle.length === 0 || Wallpaper.name(path).toLowerCase().indexOf(needle) !== -1;
        }).slice(0, root.resultLimit).map((path) => {
            return {
                "title": Wallpaper.name(path),
                "subtitle": "Set wallpaper",
                "icon": "image-x-generic",
                "kind": "wallpaper",
                "value": path,
                "id": "wallpaper:" + path
            };
        });
    }

    function activateSelected() {
        if (root.selected < 0 || root.selected >= root.results.length)
            return ;

        root.activate(root.results[root.selected]);
    }

    function activate(result) {
        if (!result)
            return ;

        if (result.kind === "app") {
            result.entry.execute();
            Settings.addLauncherHistory(result.id);
        } else if (result.kind === "builtin") {
            result.run();
            Settings.addLauncherHistory(result.id);
            if (Onyx.panel === "launcher")
                Onyx.closePanels();
            return ;
        } else if (result.kind === "command") {
            if (result.value.length > 0)
                Quickshell.execDetached(["sh", "-c", result.value]);
        } else if (result.kind === "calc") {
            if (result.value)
                Quickshell.clipboardText = result.value;
        } else if (result.kind === "emoji") {
            Quickshell.clipboardText = result.value;
        } else if (result.kind === "wallpaper") {
            Wallpaper.set(result.value);
            Settings.addLauncherHistory(result.id);
        }
        Onyx.closePanels();
    }

    readonly property var builtins: [
        {
            "id": "settings",
            "title": "Open settings",
            "subtitle": "Onyx settings",
            "icon": "preferences-system",
            "run": () => Onyx.openSettings("general")
        },
        {
            "id": "control",
            "title": "Open control center",
            "subtitle": "Audio, network, power",
            "icon": "preferences-system",
            "run": () => Onyx.openPanel("control")
        },
        {
            "id": "dashboard",
            "title": "Open dashboard",
            "subtitle": "Widgets and overview",
            "icon": "view-grid",
            "run": () => Onyx.openPanel("dashboard")
        },
        {
            "id": "notifications",
            "title": "Open notifications",
            "subtitle": "Notification history",
            "icon": "notifications",
            "run": () => Onyx.openPanel("notifications")
        },
        {
            "id": "lock",
            "title": "Lock screen",
            "subtitle": "Lock the session",
            "icon": "system-lock-screen",
            "run": () => Onyx.lock()
        },
        {
            "id": "terminal",
            "title": "Open terminal",
            "subtitle": "Default terminal",
            "icon": "utilities-terminal",
            "run": () => {
                const command = (Backend.coreSettings.general && Backend.coreSettings.general.terminal) || "kitty";
                Quickshell.execDetached(["sh", "-c", command]);
            }
        },
        {
            "id": "files",
            "title": "Open files",
            "subtitle": "Home directory",
            "icon": "system-file-manager",
            "run": () => Quickshell.execDetached(["xdg-open", Quickshell.env("HOME")])
        },
        {
            "id": "wallpaper-next",
            "title": "Next wallpaper",
            "subtitle": "Cycle the wallpaper",
            "icon": "image-x-generic",
            "run": () => Wallpaper.next()
        },
        {
            "id": "reload",
            "title": "Reload configuration",
            "subtitle": "Reload Onyx core settings",
            "icon": "view-refresh",
            "run": () => Backend.reload()
        },
        {
            "id": "logout",
            "title": "Log out",
            "subtitle": "End the Hyprland session",
            "icon": "system-log-out",
            "run": () => Onyx.power("logout")
        },
        {
            "id": "reboot",
            "title": "Reboot",
            "subtitle": "Restart the computer",
            "icon": "system-reboot",
            "run": () => Onyx.power("reboot")
        },
        {
            "id": "shutdown",
            "title": "Power off",
            "subtitle": "Shut down the computer",
            "icon": "system-shutdown",
            "run": () => Onyx.power("shutdown")
        }
    ]
}
