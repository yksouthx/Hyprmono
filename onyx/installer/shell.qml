import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    readonly property string core: Quickshell.env("ONYX_CORE") || ""
    readonly property string installScript: Quickshell.env("ONYX_INSTALL_SCRIPT") || ""
    readonly property string repoRoot: Quickshell.env("ONYX_REPO_ROOT") || ""
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string targetHome: Quickshell.env("ONYX_TARGET_HOME") || root.home
    readonly property string targetUser: Quickshell.env("ONYX_TARGET_USER") || ""
    readonly property string targetUid: Quickshell.env("ONYX_TARGET_UID") || ""
    readonly property string targetGid: Quickshell.env("ONYX_TARGET_GID") || ""
    readonly property bool isRoot: Quickshell.env("ONYX_INSTALLER_ROOT") === "1"
    readonly property var themes: [
        { "id": "obsidian", "label": "Obsidian", "color": "#d7dde5" },
        { "id": "ruby", "label": "Ruby", "color": "#e5484d" },
        { "id": "purple", "label": "Purple", "color": "#a78bfa" },
        { "id": "cream", "label": "Cream", "color": "#8a5a2b" },
        { "id": "titanium", "label": "Titanium", "color": "#9aa7b5" }
    ]
    readonly property var layouts: [
        { "id": "pill", "label": "Pill + Dynamic Island" },
        { "id": "islands", "label": "Islands" },
        { "id": "segmented", "label": "Segmented" },
        { "id": "classic", "label": "Classic" },
        { "id": "notch", "label": "Notch" },
        { "id": "minimal", "label": "Minimal" }
    ]
    readonly property var optionalChoices: [
        { "id": "cava", "label": "CAVA audio visualizer" },
        { "id": "matugen", "label": "Matugen palette helper" },
        { "id": "hypridle", "label": "Hypridle" },
        { "id": "fuzzel", "label": "Fuzzel fallback launcher" }
    ]

    property int step: 0
    property bool inspecting: false
    property bool installing: false
    property bool installed: false
    property bool installFailed: false
    property bool setupFailed: false
    property string log: ""
    property string error: ""
    property var report: ({})
    property var wallpapers: []
    property var selectedOptional: []
    property string selectedTheme: "obsidian"
    property string selectedWallpaper: ""
    property string selectedLayout: "pill"
    property string selectedMode: "balanced"
    property bool installDeps: true
    property bool installGreetd: false
    property bool installGrub: false
    property bool forceConfig: false
    property bool purgeLegacy: false

    readonly property var system: root.report.system || ({})
    readonly property var dependencies: root.report.dependencies || ({})
    readonly property var profileAdvice: root.report.profile || ({})
    property bool profileChosen: false
    readonly property var requiredPackages: root.dependencies.missing_required || []
    readonly property var optionalPackages: root.dependencies.missing_optional || []

    FloatingWindow {
        id: window
        visible: true
        width: 1080
        height: 720
        color: "#040507"
        title: "ONYX Installer"

        Rectangle {
            anchors.fill: parent
            color: "#040507"

            Column {
                anchors.fill: parent
                anchors.margins: 28
                spacing: 18

                Row {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 8
                        color: "#d7dde5"

                        Text {
                            anchors.centerIn: parent
                            text: "O"
                            color: "#0b0d10"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            text: "ONYX INSTALLER"
                            color: "#f5f7fa"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            font.letterSpacing: 3
                        }

                        Text {
                            text: "Hyprland · Quickshell · Rust · Arch Linux"
                            color: "#8f98a3"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }
                    }

                    Item { width: 1; height: 1 }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.inspecting ? "inspection in progress" : (root.installing ? "installation in progress" : "review before applying")
                        color: "#8f98a3"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#2b3037" }

                Row {
                    width: parent.width
                    height: parent.height - 118
                    spacing: 20

                    Rectangle {
                        width: 214
                        height: parent.height
                        radius: 12
                        color: "#0b0d10"
                        border.width: 1
                        border.color: "#2b3037"

                        Column {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 4

                            Repeater {
                                model: [
                                    { "title": "System", "hint": "Inspect this machine" },
                                    { "title": "Dependencies", "hint": "Review packages" },
                                    { "title": "Appearance", "hint": "Theme and bar" },
                                    { "title": "Install", "hint": "Review and apply" },
                                    { "title": "Result", "hint": "Log and finish" }
                                ]

                                Rectangle {
                                    width: parent.width
                                    height: 54
                                    radius: 8
                                    color: root.step === index ? "#1d2127" : "transparent"
                                    border.width: 1
                                    border.color: root.step === index ? "#414852" : "transparent"

                                    Rectangle {
                                        visible: root.step === index
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 2
                                        height: 24
                                        radius: 1
                                        color: "#d7dde5"
                                    }

                                    Row {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 8

                                        Text {
                                            text: index + 1
                                            color: root.step === index ? "#d7dde5" : "#8f98a3"
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 10
                                        }

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 0

                                            Text {
                                                text: modelData.title
                                                color: root.step === index ? "#f5f7fa" : "#bbbbbb"
                                                font.family: "Noto Sans"
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                text: modelData.hint
                                                color: "#666666"
                                                font.family: "Noto Sans"
                                                font.pixelSize: 8
                                            }
                                        }
                                    }
                                }
                            }

                            Item { width: 1; height: 1 }

                            Text {
                                width: parent.width
                                text: "The installer never partitions disks or assumes a boot layout. GRUB changes are opt-in and create backups."
                                color: "#8f98a3"
                                font.family: "Noto Sans"
                                font.pixelSize: 8
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 234
                        height: parent.height
                        radius: 12
                        color: "#0d0d0d"
                        border.width: 1
                        border.color: "#2b3037"
                        clip: true

                        Column {
                            anchors.fill: parent
                            anchors.margins: 22
                            spacing: 12

                            Text {
                                text: ["Inspect this machine", "Review dependencies", "Choose appearance", "Review the installation plan", "Installation result"][root.step]
                                color: "#f5f7fa"
                                font.family: "Noto Sans"
                                font.pixelSize: 22
                                font.weight: Font.Light
                            }

                            Text {
                                width: parent.width
                                text: [
                                    "ONYX first checks the distribution, hardware, session and package state. Nothing is changed on this screen.",
                                    "Mandatory packages are listed separately from optional components. The final install requires an explicit button press.",
                                    "These choices are written to ~/.config/onyx/shell.json after a successful install. You can change them later.",
                                    "This is the exact plan that will run. You can go back and change any choice before applying it.",
                                    "The operation is finished. Review the log, then close the installer and start an ONYX session."
                                ][root.step]
                                color: "#999999"
                                font.family: "Noto Sans"
                                font.pixelSize: 10
                                wrapMode: Text.WordWrap
                            }

                            Rectangle { width: parent.width; height: 1; color: "#252525" }

                            Flickable {
                                width: parent.width
                                height: parent.height - 144
                                contentWidth: width
                                contentHeight: content.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                Column {
                                    id: content
                                    width: parent.width
                                    spacing: 9

                                    Loader {
                                        width: parent.width
                                        sourceComponent: root.step === 0 ? systemPage : (root.step === 1 ? dependencyPage : (root.step === 2 ? appearancePage : (root.step === 3 ? summaryPage : resultPage)))
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8

                    Rectangle {
                        width: 90
                        height: 34
                        radius: 8
                        color: backHover.containsMouse ? "#1d2127" : "#141414"
                        border.width: 1
                        border.color: "#333333"
                        visible: root.step > 0 && !root.installing

                        Text {
                            anchors.centerIn: parent
                            text: "Back"
                            color: "#dddddd"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: backHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.step = Math.max(0, root.step - 1)
                        }
                    }

                    Rectangle {
                        width: 94
                        height: 34
                        radius: 8
                        color: refreshHover.containsMouse ? "#1d2127" : "#141414"
                        border.width: 1
                        border.color: "#333333"
                        visible: root.step === 0 && !root.installing

                        Text {
                            anchors.centerIn: parent
                            text: "Refresh"
                            color: "#dddddd"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: refreshHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.runInspection()
                        }
                    }

                    Item { width: Math.max(1, parent.width - 300); height: 1 }

                    Rectangle {
                        width: root.step === 3 ? 154 : 102
                        height: 34
                        radius: 8
                        color: nextHover.containsMouse ? "#eef1f5" : "#d7dde5"
                        visible: !root.installing && root.step < 4

                        Text {
                            anchors.centerIn: parent
                            text: root.step === 3 ? "Install ONYX" : "Continue"
                            color: "#0b0d10"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: nextHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.step === 3 ? root.beginInstall() : root.step = Math.min(3, root.step + 1)
                        }
                    }

                    Rectangle {
                        width: 100
                        height: 34
                        radius: 8
                        color: closeHover.containsMouse ? "#1d2127" : "#141414"
                        border.width: 1
                        border.color: "#333333"
                        visible: root.step === 4

                        Text {
                            anchors.centerIn: parent
                            text: "Close"
                            color: "#dddddd"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: closeHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.visible = false
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.error
                        color: "#e06c75"
                        font.family: "Noto Sans"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                        width: parent.width - 380
                        visible: root.error !== ""
                    }
                }
            }
        }
    }

    Component {
        id: systemPage

        Column {
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    { "label": "Distribution", "value": root.system.distro ? (root.system.distro.pretty || root.system.distro.name) : "not detected" },
                    { "label": "Kernel", "value": root.system.kernel || "unknown" },
                    { "label": "Architecture", "value": root.system.arch || "unknown" },
                    { "label": "CPU", "value": root.system.cpu ? (root.system.cpu.model + " · " + root.system.cpu.logical_cores + " threads") : "unknown" },
                    { "label": "Memory", "value": root.system.memory ? (Math.round(root.system.memory.total_mib) + " MiB") : "unknown" },
                    { "label": "GPU", "value": root.system.gpu ? root.system.gpu.join(", ") : "unknown" },
                    { "label": "Session", "value": root.system.display ? (root.system.display.compositor || root.system.display.session_type || "unknown") + (root.system.display.wayland ? " · Wayland" : " · not Wayland") : "unknown" }
                ]

                Row {
                    width: parent.width
                    height: 28

                    Text {
                        width: 132
                        text: modelData.label
                        color: "#8f98a3"
                        font.family: "Noto Sans"
                        font.pixelSize: 10
                    }

                    Text {
                        width: parent.width - 132
                        text: modelData.value
                        color: "#eef1f5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: "#252525" }

            Text {
                text: root.system.compatible ? "Compatibility: ready" : "Compatibility: review warnings"
                color: root.system.compatible ? "#98c379" : "#e5c07b"
                font.family: "Noto Sans"
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            Repeater {
                model: root.system.warnings || []

                Text {
                    width: parent.width
                    text: "· " + modelData
                    color: "#e5c07b"
                    font.family: "Noto Sans"
                    font.pixelSize: 9
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                width: parent.width
                text: "Required packages missing: " + (root.requiredPackages.length > 0 ? root.requiredPackages.join(", ") : "none")
                color: root.requiredPackages.length > 0 ? "#e5c07b" : "#98c379"
                font.family: "Noto Sans"
                font.pixelSize: 9
                wrapMode: Text.WordWrap
            }
        }
    }

    Component {
        id: dependencyPage

        Column {
            width: parent.width
            spacing: 5

            Text {
                width: parent.width
                text: "Mandatory packages"
                color: "#bbbbbb"
                font.family: "Noto Sans"
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Repeater {
                model: (root.dependencies.packages || []).filter((pkg) => pkg.required)

                Row {
                    width: parent.width
                    height: 22

                    Text {
                        width: 138
                        text: modelData.package
                        color: modelData.installed ? "#999999" : "#e5c07b"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 8
                    }

                    Text {
                        width: parent.width - 188
                        text: modelData.purpose
                        color: "#8f98a3"
                        font.family: "Noto Sans"
                        font.pixelSize: 8
                        elide: Text.ElideRight
                    }

                    Text {
                        width: 50
                        text: modelData.installed ? "present" : "missing"
                        color: modelData.installed ? "#98c379" : "#e5c07b"
                        font.family: "Noto Sans"
                        font.pixelSize: 8
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: "#252525" }

            Text {
                width: parent.width
                text: "Optional components"
                color: "#bbbbbb"
                font.family: "Noto Sans"
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Repeater {
                model: root.optionalChoices

                Row {
                    width: parent.width
                    height: 28
                    spacing: 6

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 4
                        color: root.selectedOptional.indexOf(modelData.id) !== -1 ? "#d7dde5" : "#13161a"
                        border.width: 1
                        border.color: "#414852"
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            text: root.selectedOptional.indexOf(modelData.id) !== -1 ? "✓" : ""
                            color: "#0b0d10"
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: "#dddddd"
                        font.family: "Noto Sans"
                        font.pixelSize: 9
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleOptional(modelData.id)
                    }
                }
            }

            Text {
                width: parent.width
                text: "Quickshell itself is required for the graphical installer and the shell. The installer will not silently add optional components."
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 8
                wrapMode: Text.WordWrap
            }
        }
    }

    Component {
        id: appearancePage

        Column {
            width: parent.width
            spacing: 10

            Text {
                text: "Theme"
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Row {
                width: parent.width
                spacing: 7

                Repeater {
                    model: root.themes

                    Rectangle {
                        width: (parent.width - 28) / 5
                        height: 54
                        radius: 8
                        color: root.selectedTheme === modelData.id ? "#1d2127" : "#141414"
                        border.width: 1
                        border.color: root.selectedTheme === modelData.id ? "#d7dde5" : "#333333"

                        Column {
                            anchors.centerIn: parent
                            spacing: 4

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 18
                                height: 18
                                radius: 9
                                color: modelData.color
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                color: "#dddddd"
                                font.family: "Noto Sans"
                                font.pixelSize: 8
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedTheme = modelData.id
                        }
                    }
                }
            }

            Text {
                text: "Top bar"
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                width: parent.width
                spacing: 5

                Repeater {
                    model: root.layouts

                    Rectangle {
                        width: optionText.implicitWidth + 16
                        height: 26
                        radius: 6
                        color: root.selectedLayout === modelData.id ? "#d7dde5" : "#141414"
                        border.width: 1
                        border.color: root.selectedLayout === modelData.id ? "#d7dde5" : "#333333"

                        Text {
                            id: optionText
                            anchors.centerIn: parent
                            text: modelData.label
                            color: root.selectedLayout === modelData.id ? "#0b0d10" : "#dddddd"
                            font.family: "Noto Sans"
                            font.pixelSize: 8
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedLayout = modelData.id
                        }
                    }
                }
            }

            Text {
                text: "Performance profile"
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Row {
                width: parent.width
                spacing: 6

                Repeater {
                    model: [
                        { "id": "balanced", "label": "Balanced" },
                        { "id": "visual", "label": "Visual" },
                        { "id": "minimal", "label": "Minimal" }
                    ]

                    Rectangle {
                        width: (parent.width - 12) / 3
                        height: 28
                        radius: 6
                        color: root.selectedMode === modelData.id ? "#d7dde5" : "#141414"
                        border.width: 1
                        border.color: root.selectedMode === modelData.id ? "#d7dde5" : "#333333"

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: root.selectedMode === modelData.id ? "#0b0d10" : "#dddddd"
                            font.family: "Noto Sans"
                            font.pixelSize: 9
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.profileChosen = true;
                                root.selectedMode = modelData.id;
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: !!root.profileAdvice.recommended
                text: (root.profileAdvice.current ? "Current profile: " + root.profileAdvice.current + ". " : "") + "Suggested for this machine: " + (root.profileAdvice.recommended || "") + " (" + (root.profileAdvice.reason || "") + "). Gaming is a runtime mode: it switches on by itself for fullscreen games."
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 9
                wrapMode: Text.WordWrap
            }

            Text {
                text: "Wallpaper (optional)"
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                width: parent.width
                spacing: 6

                Repeater {
                    model: root.wallpapers.slice(0, 8)

                    Rectangle {
                        width: 104
                        height: 62
                        radius: 6
                        color: "#13161a"
                        border.width: 1
                        border.color: root.selectedWallpaper === modelData ? "#d7dde5" : "#333333"
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: "file://" + modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedWallpaper = modelData
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: root.wallpapers.length === 0
                text: "No wallpapers found. You can select one later in Settings."
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 8
            }
        }
    }

    Component {
        id: summaryPage

        Column {
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    { "label": "Theme", "value": root.selectedTheme },
                    { "label": "Bar layout", "value": root.selectedLayout },
                    { "label": "Performance", "value": root.selectedMode },
                    { "label": "Wallpaper", "value": root.selectedWallpaper ? root.selectedWallpaper.split("/").pop() : "none" },
                    { "label": "Required packages", "value": root.requiredPackages.length > 0 ? root.requiredPackages.join(", ") : "already present" },
                    { "label": "Optional packages", "value": root.selectedOptional.length > 0 ? root.selectedOptional.join(", ") : "none" },
                    { "label": "greetd", "value": root.installGreetd ? "configure" : "skip" },
                    { "label": "GRUB", "value": root.installGrub ? "configure theme" : "skip" },
                    { "label": "Legacy rice", "value": root.purgeLegacy ? "quarantine old configs" : "keep" }
                ]

                Row {
                    width: parent.width
                    height: 28

                    Text {
                        width: 142
                        text: modelData.label
                        color: "#8f98a3"
                        font.family: "Noto Sans"
                        font.pixelSize: 9
                    }

                    Text {
                        width: parent.width - 142
                        text: modelData.value
                        color: "#eef1f5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: "#252525" }

            Row {
                spacing: 8

                Repeater {
                    model: [
                        { "key": "deps", "label": "Install missing packages" },
                        { "key": "greetd", "label": "Configure greetd" },
                        { "key": "grub", "label": "Apply ONYX GRUB theme" },
                        { "key": "legacy", "label": "Quarantine legacy rices" }
                    ]

                    Row {
                        spacing: 5

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 3
                            color: root.flag(modelData.key) ? "#d7dde5" : "#13161a"
                            border.width: 1
                            border.color: "#414852"

                            Text {
                                anchors.centerIn: parent
                                text: root.flag(modelData.key) ? "✓" : ""
                                color: "#0b0d10"
                                font.pixelSize: 9
                            }
                        }

                        Text {
                            text: modelData.label
                            color: "#cccccc"
                            font.family: "Noto Sans"
                            font.pixelSize: 9
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleFlag(modelData.key)
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Press Install ONYX to run the reviewed plan. Administrative changes are handled by the system authentication prompt."
                color: "#8f98a3"
                font.family: "Noto Sans"
                font.pixelSize: 8
                wrapMode: Text.WordWrap
            }
        }
    }

    Component {
        id: resultPage

        Column {
            width: parent.width
            spacing: 8

            Text {
                text: root.installFailed ? "Installation failed" : (root.installed ? "Installation complete" : "Running installation…")
                color: root.installFailed ? "#e06c75" : (root.installed ? "#98c379" : "#e5c07b")
                font.family: "Noto Sans"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                visible: root.setupFailed
                text: "Installation completed, but the initial appearance settings could not be saved. Open Settings after login."
                color: "#e5c07b"
                font.family: "Noto Sans"
                font.pixelSize: 9
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: root.log.length > 0 ? root.log : "Waiting for installer output…"
                color: "#999999"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 8
                wrapMode: Text.WrapAnywhere
            }
        }
    }

    Process {
        id: inspectProcess
        command: root.core ? [root.core, "inspect"] : ["false"]
        stdout: StdioCollector {
            id: inspectOut
        }
        stderr: StdioCollector {
            id: inspectErr
        }
        onRunningChanged: root.inspecting = inspectProcess.running
        onExited: (code) => {
            if (code === 0) {
                try {
                    root.report = JSON.parse(inspectOut.text);
                    root.error = "";
                    // Start from the profile already configured, or else the
                    // one suggested for this hardware. A choice already made
                    // in this window is not overridden.
                    const start = root.profileAdvice.current || root.profileAdvice.recommended;
                    if (start && !root.profileChosen)
                        root.selectedMode = start;
                } catch (error) {
                    root.error = "inspection returned invalid JSON";
                }
            } else {
                root.error = inspectErr.text || "inspection failed";
            }
        }
    }

    Process {
        id: wallpaperProcess
        command: ["sh", "-c", "find \"$1/Pictures/onyx/wallpapers\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort", "onyx", root.targetHome]
        stdout: StdioCollector {
            id: wallpaperOut
        }
        onExited: (code) => {
            root.wallpapers = wallpaperOut.text.split("\n").filter((line) => line.trim().length > 0);
        }
    }

    Process {
        id: installProcess
        running: false
        stdout: StdioCollector {
            id: installOut
            onTextChanged: root.log = text
        }
        stderr: StdioCollector {
            id: installErr
            onTextChanged: root.log = text
        }
        onExited: (code) => {
            root.installing = false;
            root.installFailed = code !== 0;
            root.installed = code === 0;
            if (code !== 0)
                root.error = "installer exited with code " + code;
            else
                root.applySetup();
        }
    }

    Process {
        id: setupProcess
        running: false
        stdout: StdioCollector {
            id: setupOut
            onTextChanged: root.log += "\n" + text
        }
        stderr: StdioCollector {
            id: setupErr
            onTextChanged: root.log += "\n" + text
        }
        onExited: (code) => {
            root.setupFailed = code !== 0;
            if (code !== 0)
                root.error = "setup persistence failed";
        }
    }

    Component.onCompleted: {
        root.runInspection();
        wallpaperProcess.running = true;
    }

    function runInspection() {
        if (!root.core) {
            root.error = "onyx-core was not provided by the installer launcher";
            return ;
        }
        root.inspecting = true;
        root.error = "";
        inspectProcess.running = true;
    }

    function toggleOptional(id) {
        const index = root.selectedOptional.indexOf(id);
        if (index === -1)
            root.selectedOptional = root.selectedOptional.concat([id]);
        else {
            root.selectedOptional = root.selectedOptional.slice();
            root.selectedOptional.splice(index, 1);
        }
    }

    function toggleFlag(key) {
        if (key === "deps")
            root.installDeps = !root.installDeps;
        else if (key === "greetd")
            root.installGreetd = !root.installGreetd;
        else if (key === "grub")
            root.installGrub = !root.installGrub;
        else if (key === "legacy")
            root.purgeLegacy = !root.purgeLegacy;
    }

    function flag(key) {
        if (key === "deps")
            return root.installDeps;
        if (key === "greetd")
            return root.installGreetd;
        if (key === "legacy")
            return root.purgeLegacy;
        return root.installGrub;
    }

    function beginInstall() {
        if (root.core.length === 0 || root.installScript.length === 0) {
            root.error = "installer paths are missing";
            return ;
        }
        root.installing = true;
        root.installFailed = false;
        root.installed = false;
        root.setupFailed = false;
        root.log = "";
        root.error = "";
        root.step = 4;
        const flags = ["--yes", "--skip-build"];
        if (!root.installDeps)
            flags.push("--no-deps");
        if (!root.installGreetd)
            flags.push("--no-greetd");
        if (!root.installGrub)
            flags.push("--no-grub");
        if (root.forceConfig)
            flags.push("--force-config");
        if (root.purgeLegacy)
            flags.push("--purge-legacy");
        // install.sh applies the profile and adds its packages. A runtime mode
        // kept from an existing configuration (gaming) is not an install choice.
        if (["balanced", "visual", "minimal"].indexOf(root.selectedMode) >= 0)
            flags.push("--profile", root.selectedMode);
        if (root.selectedOptional.length > 0) {
            flags.push("--optional");
            flags.push(root.selectedOptional.join(","));
        }
        if (root.isRoot) {
            installProcess.command = ["env", "ONYX_TARGET_HOME=" + root.targetHome, "ONYX_TARGET_USER=" + root.targetUser, "ONYX_TARGET_UID=" + root.targetUid, "ONYX_TARGET_GID=" + root.targetGid, "ONYX_CORE_BINARY=" + root.core, "bash", root.installScript].concat(flags);
        } else {
            installProcess.command = ["pkexec", "env", "ONYX_TARGET_HOME=" + root.targetHome, "ONYX_TARGET_USER=" + root.targetUser, "ONYX_TARGET_UID=" + root.targetUid, "ONYX_TARGET_GID=" + root.targetGid, "ONYX_CORE_BINARY=" + root.core, "bash", root.installScript].concat(flags);
        }
        installProcess.running = true;
    }

    function applySetup() {
        const args = [root.core, "setup", "--config-dir", root.targetHome + "/.config/onyx"];
        if (root.selectedTheme)
            args.push("--theme", root.selectedTheme);
        if (root.selectedWallpaper)
            args.push("--wallpaper", root.selectedWallpaper);
        if (root.selectedLayout)
            args.push("--bar-layout", root.selectedLayout);
        if (root.selectedMode)
            args.push("--mode", root.selectedMode);
        args.push("--first-run", "false");
        setupProcess.command = (root.isRoot && root.targetUser && root.targetUser !== "root")
            ? ["runuser", "-u", root.targetUser, "--"].concat(args)
            : args;
        setupProcess.running = true;
    }
}
