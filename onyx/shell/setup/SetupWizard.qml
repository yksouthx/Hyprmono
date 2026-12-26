import QtQuick
import Quickshell
import Quickshell.Wayland
import "../settings/controls"
import "../components"
import qs

PanelWindow {
    id: root

    readonly property var steps: [
        { "title": "Welcome", "hint": "Meet ONYX" },
        { "title": "Hardware", "hint": "Compatibility" },
        { "title": "Wallpaper", "hint": "Set the scene" },
        { "title": "Theme", "hint": "Visual identity" },
        { "title": "Top bar", "hint": "Choose a layout" },
        { "title": "Performance", "hint": "Tune the machine" },
        { "title": "Extras", "hint": "Optional services" },
        { "title": "GRUB", "hint": "Boot inspection" },
        { "title": "Summary", "hint": "Review and finish" }
    ]
    readonly property var themes: [
        { "id": "obsidian", "label": "Obsidian", "color": "#d7dde5", "note": "Neutral, precise" },
        { "id": "ruby", "label": "Ruby", "color": "#e5484d", "note": "Warm signal" },
        { "id": "purple", "label": "Purple", "color": "#a78bfa", "note": "Quiet contrast" },
        { "id": "cream", "label": "Cream", "color": "#8a5a2b", "note": "Paper-like" },
        { "id": "titanium", "label": "Titanium", "color": "#9aa7b5", "note": "Cool metal" }
    ]
    readonly property var layouts: [
        { "id": "pill", "label": "Pill", "note": "Centered Dynamic Island" },
        { "id": "islands", "label": "Islands", "note": "Separate groups" },
        { "id": "segmented", "label": "Segmented", "note": "One continuous strip" },
        { "id": "classic", "label": "Classic", "note": "Traditional bar" },
        { "id": "notch", "label": "Notch", "note": "Center cut-out" },
        { "id": "minimal", "label": "Minimal", "note": "Only essentials" }
    ]
    readonly property var system: Backend.inspect.system || ({})
    readonly property var dependencies: Backend.inspect.dependencies || ({})
    readonly property var grub: Backend.grub || ({})

    property int step: 0
    property bool complete: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: Settings.firstRun === true && !root.complete && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-setup"

    onVisibleChanged: {
        if (visible) {
            Onyx.closePanels();
            Backend.requestInspect();
            Backend.requestGrub();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
    }

    PanelSurface {
        anchors.fill: parent
        anchors.margins: Theme.dp(32)
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Row {
            anchors.fill: parent

            Rectangle {
                width: Theme.dp(238)
                height: parent.height
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.surfaceAlt }
                    GradientStop { position: 1.0; color: Theme.surface }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.dp(18)
                    spacing: Theme.dp(4)

                    Row {
                        width: parent.width
                        spacing: Theme.dp(9)

                        Rectangle {
                            width: Theme.dp(30)
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: Theme.accent

                            Text {
                                anchors.centerIn: parent
                                text: "O"
                                color: Theme.onAccent
                                font.family: Theme.displayFont
                                font.pixelSize: Theme.fs(16)
                                font.weight: Font.Bold
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                text: "ONYX"
                                color: Theme.fg
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.fs(13)
                                font.letterSpacing: 2
                            }

                            Text {
                                text: "first-run setup"
                                color: Theme.muted
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(8)
                            }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: Theme.border }

                    Repeater {
                        model: root.steps

                        Rectangle {
                            width: parent.width
                            height: Theme.dp(34)
                            radius: Theme.radiusSmall
                            color: root.step === index ? Theme.accentSoft : "transparent"
                            border.width: 1
                            border.color: root.step === index ? Theme.accentBorder : "transparent"

                            Rectangle {
                                visible: root.step === index
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: Theme.dp(18)
                                radius: 1
                                color: Theme.accent
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.dp(8)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.dp(8)

                                Text {
                                    text: index + 1
                                    color: root.step === index ? Theme.accent : Theme.muted
                                    font.family: Theme.monoFont
                                    font.pixelSize: Theme.fs(9)
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 0

                                    Text {
                                        text: modelData.title
                                        color: root.step === index ? Theme.accent : Theme.fg
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(10)
                                    }

                                    Text {
                                        text: modelData.hint
                                        color: Theme.muted
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(8)
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 1 }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.border
                    }

                    Text {
                        width: parent.width
                        text: "Every choice can be changed later in Settings."
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(8)
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Rectangle { width: 1; height: parent.height; color: Theme.border }

            Item {
                width: parent.width - Theme.dp(239)
                height: parent.height

                Flickable {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.dp(32)
                    anchors.rightMargin: Theme.dp(32)
                    anchors.topMargin: Theme.dp(26)
                    anchors.bottomMargin: Theme.dp(78)
                    contentWidth: width
                    contentHeight: body.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: body
                        width: parent.width
                        spacing: Theme.dp(12)

                        Text {
                            text: "ONYX / SETUP"
                            color: Theme.accent
                            font.family: Theme.monoFont
                            font.pixelSize: Theme.fs(8)
                            font.letterSpacing: 1.4
                        }

                        Text {
                            text: root.steps[root.step].title
                            color: Theme.fg
                            font.family: Theme.displayFont
                            font.pixelSize: Theme.fs(26)
                            font.weight: Font.Light
                            font.letterSpacing: 0.3
                        }

                        Text {
                            width: parent.width
                            text: root.steps[root.step].hint
                            color: Theme.muted
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(10)
                        }

                        Rectangle { width: parent.width; height: 1; color: Theme.border }

                        Loader {
                            width: parent.width
                            sourceComponent: {
                                switch (root.step) {
                                case 0: return welcomePage;
                                case 1: return hardwarePage;
                                case 2: return wallpaperPage;
                                case 3: return themePage;
                                case 4: return barPage;
                                case 5: return performancePage;
                                case 6: return extrasPage;
                                case 7: return grubPage;
                                default: return summaryPage;
                                }
                            }
                        }
                    }
                }

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theme.dp(26)
                    spacing: Theme.dp(7)

                    Rectangle {
                        width: Theme.dp(78)
                        height: Theme.dp(34)
                        radius: Theme.radiusSmall
                        color: backHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                        border.width: 1
                        border.color: Theme.border
                        visible: root.step > 0

                        Text {
                            anchors.centerIn: parent
                            text: "Back"
                            color: Theme.fg
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(10)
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
                        width: Theme.dp(112)
                        height: Theme.dp(34)
                        radius: Theme.radiusSmall
                        color: skipHover.containsMouse ? Theme.hover : "transparent"
                        border.width: 1
                        border.color: Theme.border
                        visible: root.step >= 5 && root.step < 8

                        Text {
                            anchors.centerIn: parent
                            text: "Skip optional"
                            color: Theme.muted
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(9)
                        }

                        MouseArea {
                            id: skipHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.step = 8
                        }
                    }

                    Item { width: 1; height: 1 }

                    Rectangle {
                        width: root.step === 8 ? Theme.dp(118) : Theme.dp(88)
                        height: Theme.dp(34)
                        radius: Theme.radiusSmall
                        color: nextHover.containsMouse ? Theme.accent : Theme.accentSoft
                        border.width: 1
                        border.color: Theme.accentBorder

                        Text {
                            anchors.centerIn: parent
                            text: root.step === 8 ? "Finish setup" : "Continue"
                            color: root.step === 8 ? Theme.onAccent : Theme.accent
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(10)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: nextHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.step === 8 ? root.finish() : root.step = Math.min(8, root.step + 1)
                        }
                    }
                }
            }
        }
    }

    Component {
        id: welcomePage

        Column {
            width: parent.width
            spacing: Theme.dp(14)

            Text {
                width: parent.width
                text: "A quiet, precise desktop built around Hyprland, Quickshell and a small Rust service layer."
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(13)
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: "This wizard writes only ONYX user configuration. It does not modify partitions, kernels or your bootloader. GRUB changes remain explicit and reversible."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: Theme.dp(78)
                radius: Theme.radius
                color: Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.dp(12)
                    spacing: 3

                    Text {
                        text: root.system.compatible === true ? "Compatibility check passed" : "Review compatibility"
                        color: root.system.compatible === true ? Theme.success : Theme.warning
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(11)
                        font.weight: Font.Medium
                    }

                    Text {
                        text: (root.system.distro ? (root.system.distro.pretty || root.system.distro.name) : "Unknown distribution")
                            + " · " + (root.system.cpu ? root.system.cpu.model : "Unknown CPU")
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Text {
                        text: root.system.warnings && root.system.warnings.length > 0
                            ? root.system.warnings.join("  ·  ")
                            : "No blocking warnings."
                        color: root.system.warnings && root.system.warnings.length > 0 ? Theme.warning : Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(8)
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }
            }
        }
    }

    Component {
        id: hardwarePage

        Column {
            width: parent.width
            spacing: Theme.dp(8)

            Repeater {
                model: [
                    { "label": "Distribution", "value": root.system.distro ? (root.system.distro.pretty || root.system.distro.name) : "Unknown" },
                    { "label": "Kernel", "value": root.system.kernel || "Unknown" },
                    { "label": "CPU", "value": root.system.cpu ? (root.system.cpu.model || "Unknown") : "Unknown" },
                    { "label": "Logical cores", "value": root.system.cpu ? String(root.system.cpu.logical_cores || 0) : "0" },
                    { "label": "Memory", "value": root.system.memory ? (Math.round(root.system.memory.total_mib || 0) + " MiB") : "Unknown" },
                    { "label": "GPU", "value": root.system.gpu ? root.system.gpu.join(", ") : "Unknown" },
                    { "label": "Session", "value": (root.system.display ? (root.system.display.compositor || root.system.display.session_type || "unknown") : "unknown") + (root.system.display && root.system.display.wayland ? " · Wayland" : " · not Wayland") }
                ]

                Row {
                    width: parent.width
                    height: Theme.dp(30)

                    Text {
                        width: Theme.dp(138)
                        text: modelData.label
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(10)
                    }

                    Text {
                        width: parent.width - Theme.dp(138)
                        text: modelData.value
                        color: Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(10)
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border }

            Text {
                text: "Dependencies"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                text: (root.dependencies.missing_required || []).length > 0
                    ? "Missing required: " + (root.dependencies.missing_required || []).join(", ")
                    : "All required packages are present."
                color: (root.dependencies.missing_required || []).length > 0 ? Theme.warning : Theme.success
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: (root.dependencies.missing_optional || []).length > 0
                    ? "Optional, not installed: " + (root.dependencies.missing_optional || []).join(", ")
                    : "Optional components are available."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }
        }
    }

    Component {
        id: wallpaperPage

        Column {
            width: parent.width
            spacing: Theme.dp(10)

            Text {
                width: parent.width
                text: (Backend.wallpapers || []).length > 0
                    ? "Choose a wallpaper from your ONYX collection."
                    : "No wallpapers found yet. You can add images to ~/Pictures/onyx/wallpapers and rescan later."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: Text.WordWrap
            }

            Flow {
                width: parent.width
                spacing: Theme.dp(8)

                Repeater {
                    model: (Backend.wallpapers || []).slice(0, 12)

                    Rectangle {
                        width: Theme.dp(148)
                        height: Theme.dp(88)
                        radius: Theme.radiusSmall
                        color: Theme.surfaceAlt
                        border.width: 1
                        border.color: Settings.wallpaperPath === modelData ? Theme.accent : Theme.border
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: "file://" + modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: Settings.wallpaperPath === modelData ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(0, 0, 0, 0.28)
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: Theme.dp(7)
                            text: modelData.split("/").pop()
                            color: "#ffffff"
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(8)
                            elide: Text.ElideMiddle
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Settings.setWallpaper(modelData, "")
                        }
                    }
                }
            }

            ActionRow {
                width: parent.width
                label: "Refresh wallpaper collection"
                description: "Ask onyx-core to scan the wallpaper directory again"
                buttonText: "Rescan"
                onClicked: Backend.action("rescan-wallpapers", null, null, null)
            }
        }
    }

    Component {
        id: themePage

        Column {
            width: parent.width
            spacing: Theme.dp(10)

            Text {
                width: parent.width
                text: "Themes alter the ONYX palette while keeping the same spacing, typography and interaction model."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: root.themes

                Rectangle {
                    width: parent.width
                    height: Theme.dp(54)
                    radius: Theme.radiusSmall
                    color: Settings.theme === modelData.id ? Theme.accentSoft : Theme.surfaceAlt
                    border.width: 1
                    border.color: Settings.theme === modelData.id ? Theme.accentBorder : Theme.border

                    Row {
                        anchors.fill: parent
                        anchors.margins: Theme.dp(10)
                        spacing: Theme.dp(10)

                        Rectangle {
                            width: Theme.dp(24)
                            height: Theme.dp(24)
                            radius: width / 2
                            color: modelData.color
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: modelData.label
                                color: Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(11)
                            }

                            Text {
                                text: modelData.note
                                color: Theme.muted
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(8)
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Settings.setTheme(modelData.id)
                    }
                }
            }
        }
    }

    Component {
        id: barPage

        Column {
            width: parent.width
            spacing: Theme.dp(10)

            Text {
                width: parent.width
                text: "The pill layout keeps the Dynamic Island centered while other modules stay in quiet, compact groups."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: Text.WordWrap
            }

            Grid {
                width: parent.width
                columns: 2
                spacing: Theme.dp(8)

                Repeater {
                    model: root.layouts

                    Rectangle {
                        width: (parent.width - Theme.dp(8)) / 2
                        height: Theme.dp(48)
                        radius: Theme.radiusSmall
                        color: Settings.barLayout === modelData.id ? Theme.accentSoft : Theme.surfaceAlt
                        border.width: 1
                        border.color: Settings.barLayout === modelData.id ? Theme.accentBorder : Theme.border

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.dp(10)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: modelData.label
                                color: Settings.barLayout === modelData.id ? Theme.accent : Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(11)
                            }

                            Text {
                                text: modelData.note
                                color: Theme.muted
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(8)
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Settings.set("barLayout", modelData.id)
                        }
                    }
                }
            }

            ChoiceRow {
                width: parent.width
                label: "Position"
                options: [
                    { "value": "top", "label": "Top" },
                    { "value": "bottom", "label": "Bottom" }
                ]
                value: Settings.barPosition
                onSelected: (value) => Settings.set("barPosition", value)
            }
        }
    }

    Component {
        id: performancePage

        Column {
            width: parent.width
            spacing: Theme.dp(10)

            ChoiceRow {
                width: parent.width
                label: "Profile"
                options: [
                    { "value": "balanced", "label": "Balanced" },
                    { "value": "visual", "label": "Visual" },
                    { "value": "minimal", "label": "Minimal" },
                    { "value": "gaming", "label": "Gaming" }
                ]
                value: Settings.mode
                onSelected: (value) => Settings.setMode(value)
            }

            Text {
                width: parent.width
                text: "Balanced is the default for the Intel UHD 620 target. Visual allows faster sampling and more motion. Minimal turns off compositor animations, blur and the audio visualizer and samples half as often. Gaming slows sampling and disables effects while a game is focused."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }

            ToggleRow {
                width: parent.width
                label: "Animations"
                description: "Use lightweight transitions for panels and the island"
                checked: Settings.animations
                onToggled: (value) => Settings.set("animations", value)
            }

            ToggleRow {
                width: parent.width
                label: "Compositor blur"
                description: "Disable on low-end integrated graphics if frames drop"
                checked: Settings.blur
                onToggled: (value) => Settings.set("blur", value)
            }

            SliderRow {
                width: parent.width
                label: "Backend sample interval"
                value: Settings.sampleIntervalMs
                from: 250
                to: 3000
                step: 50
                suffix: "ms"
                onMoved: (value) => Settings.set("sampleIntervalMs", Math.round(value))
            }
        }
    }

    Component {
        id: extrasPage

        Column {
            width: parent.width
            spacing: Theme.dp(6)

            ToggleRow {
                width: parent.width
                label: "Audio visualizer"
                description: "Allow CAVA to run while media is playing"
                checked: Settings.cavaEnabled
                onToggled: (value) => Settings.set("cavaEnabled", value)
            }

            ToggleRow {
                width: parent.width
                label: "Clipboard history"
                description: "Enable the clipboard panel and history commands"
                checked: Settings.clipboardEnabled
                onToggled: (value) => Settings.set("clipboardEnabled", value)
            }

            ToggleRow {
                width: parent.width
                label: "Group notifications"
                description: "Stack notifications from the same application"
                checked: Settings.notificationsGrouping
                onToggled: (value) => Settings.set("notificationsGrouping", value)
            }

            ToggleRow {
                width: parent.width
                label: "Idle lock"
                description: "Lock the session after the configured idle period"
                checked: Settings.idleLockEnabled
                onToggled: (value) => Settings.set("idleLockEnabled", value)
            }

            ToggleRow {
                width: parent.width
                label: "Auto-hide the top bar"
                description: "Reveal the bar when the pointer reaches the screen edge"
                checked: Settings.barAutoHide
                onToggled: (value) => Settings.set("barAutoHide", value)
            }

            Text {
                width: parent.width
                text: "Extras are optional. You can change them at any time in Settings."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }
        }
    }

    Component {
        id: grubPage

        Column {
            width: parent.width
            spacing: Theme.dp(8)

            Text {
                width: parent.width
                text: root.grub.detected
                    ? "Bootloader detected: " + (root.grub.bootloader || "unknown")
                    : "No bootloader was detected by read-only inspection."
                color: root.grub.detected ? Theme.fg : Theme.warning
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(11)
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: [
                    { "label": "Config", "value": root.grub.config_path || "not found" },
                    { "label": "Default entry", "value": root.grub.default_entry || "not set" },
                    { "label": "Timeout", "value": root.grub.timeout !== undefined ? (root.grub.timeout + " s") : "not set" },
                    { "label": "Theme", "value": root.grub.theme || (root.grub.theme_installed ? "ONYX installed" : "not set") },
                    { "label": "Kernels", "value": String((root.grub.kernels || []).length) },
                    { "label": "Verified entries", "value": String((root.grub.entries || []).length) }
                ]

                Row {
                    width: parent.width
                    height: Theme.dp(28)

                    Text {
                        width: Theme.dp(124)
                        text: modelData.label
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    Text {
                        width: parent.width - Theme.dp(124)
                        text: modelData.value
                        color: Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(9)
                        elide: Text.ElideRight
                    }
                }
            }

            Text {
                width: parent.width
                text: "This wizard only inspects GRUB. Theme, timeout, default entry and regeneration changes are available in Settings → GRUB and always require confirmation and a backup."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }

            ActionRow {
                width: parent.width
                label: "Refresh boot inspection"
                description: "Re-read GRUB configuration and kernel files"
                buttonText: "Refresh"
                onClicked: Backend.requestGrub()
            }

            ActionRow {
                width: parent.width
                label: "Open GRUB settings"
                description: "Finish setup first; GRUB management is available in Settings"
                buttonText: "Later"
                onClicked: root.step = 8
            }
        }
    }

    Component {
        id: summaryPage

        Column {
            width: parent.width
            spacing: Theme.dp(9)

            Repeater {
                model: [
                    { "label": "Theme", "value": Settings.theme },
                    { "label": "Wallpaper", "value": Settings.wallpaperPath ? Settings.wallpaperPath.split("/").pop() : "none selected" },
                    { "label": "Top bar", "value": Settings.barLayout + " · " + Settings.barPosition },
                    { "label": "Dynamic Island", "value": Settings.islandEnabled ? (Settings.islandShowMedia ? "media + profile" : "profile") : "disabled" },
                    { "label": "Performance", "value": Settings.mode },
                    { "label": "Animations", "value": Settings.animations ? "on" : "off" },
                    { "label": "Blur", "value": Settings.blur ? "on" : "off" },
                    { "label": "Bootloader", "value": root.grub.bootloader || "not detected" }
                ]

                Row {
                    width: parent.width
                    height: Theme.dp(30)

                    Text {
                        width: Theme.dp(138)
                        text: modelData.label
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(10)
                    }

                    Text {
                        width: parent.width - Theme.dp(138)
                        text: modelData.value
                        color: Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(10)
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border }

            Text {
                width: parent.width
                text: "Finishing writes this configuration to ~/.config/onyx/shell.json and marks setup complete. You can reopen every section from Settings."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }
        }
    }

    function finish() {
        Settings.set("firstRun", false);
        Settings.saveNow();
        root.complete = true;
        Onyx.closePanels();
    }
}
