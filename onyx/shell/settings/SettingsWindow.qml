import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import qs

PanelWindow {
    id: root

    property bool standalone: false

    readonly property var pages: [
        { "id": "general", "label": "General", "icon": "preferences-system" },
        { "id": "appearance", "label": "Appearance", "icon": "preferences-desktop-theme" },
        { "id": "themes", "label": "Themes", "icon": "preferences-desktop-theme" },
        { "id": "wallpaper", "label": "Wallpapers", "icon": "image-x-generic" },
        { "id": "bar", "label": "Top bar", "icon": "preferences-desktop-panels" },
        { "id": "dynamic-island", "label": "Dynamic Island", "icon": "media-playback-start" },
        { "id": "widgets", "label": "Widgets", "icon": "view-grid" },
        { "id": "notifications", "label": "Notifications", "icon": "notifications" },
        { "id": "control-center", "label": "Control Center", "icon": "applications-utilities" },
        { "id": "audio", "label": "Audio", "icon": "audio-volume-high" },
        { "id": "network", "label": "Network", "icon": "network-wireless" },
        { "id": "bluetooth", "label": "Bluetooth", "icon": "bluetooth" },
        { "id": "displays", "label": "Displays", "icon": "video-display" },
        { "id": "performance", "label": "Performance", "icon": "utilities-system-monitor" },
        { "id": "gaming", "label": "Gaming Mode", "icon": "applications-games" },
        { "id": "startup", "label": "Startup", "icon": "system-run" },
        { "id": "services", "label": "Services", "icon": "system-software-update" },
        { "id": "updates", "label": "System updates", "icon": "software-update-available" },
        { "id": "grub", "label": "GRUB", "icon": "drive-harddisk" },
        { "id": "system", "label": "System information", "icon": "computer" },
        { "id": "profiles", "label": "Profiles", "icon": "user-identity" },
        { "id": "transfer", "label": "Import & export", "icon": "document-send" },
        { "id": "backup", "label": "Backup & restore", "icon": "document-save" },
        { "id": "weather", "label": "Weather", "icon": "weather-few-clouds" },
        { "id": "launcher", "label": "Launcher", "icon": "system-search" },
        { "id": "advanced", "label": "Advanced", "icon": "applications-utilities" }
    ]
    readonly property string pageId: root.pages.some((page) => page.id === Onyx.settingsPage) ? Onyx.settingsPage : "general"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: Onyx.panel === "settings" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-settings"

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim

        MouseArea {
            anchors.fill: parent
            onClicked: {
                Onyx.closePanels();
                if (root.standalone)
                    Qt.quit();
            }
        }
    }

    PanelSurface {
        anchors.fill: parent
        anchors.topMargin: Theme.dp(36) + (Settings.barPosition === "bottom" ? 0 : Theme.barHeight)
        anchors.bottomMargin: Theme.dp(36) + (Settings.barPosition === "bottom" ? Theme.barHeight : 0)
        anchors.leftMargin: Theme.dp(36)
        anchors.rightMargin: Theme.dp(36)
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Row {
            anchors.fill: parent

            Rectangle {
                width: Theme.dp(224)
                height: parent.height
                color: Theme.surface
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.surfaceAlt }
                    GradientStop { position: 1.0; color: Theme.surface }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.dp(14)
                    spacing: Theme.dp(6)

                    Row {
                        width: parent.width
                        spacing: Theme.dp(8)

                        Rectangle {
                            width: Theme.dp(26)
                            height: Theme.dp(26)
                            radius: Theme.radiusSmall
                            color: Theme.accent

                            Text {
                                anchors.centerIn: parent
                                text: "O"
                                color: Theme.onAccent
                                font.family: Theme.displayFont
                                font.pixelSize: Theme.fs(14)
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
                                font.pixelSize: Theme.fs(12)
                                font.letterSpacing: 2
                            }

                            Text {
                                text: "settings"
                                color: Theme.textFaint
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.fs(8)
                                font.letterSpacing: 0.8
                            }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: Theme.border }

                    Flickable {
                        width: parent.width
                        height: parent.height - Theme.dp(112)
                        contentHeight: navColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: navColumn
                            width: parent.width
                            spacing: Theme.dp(2)

                            Repeater {
                                model: root.pages

                                Rectangle {
                                    width: parent.width
                                    height: Theme.dp(32)
                                    radius: Theme.radiusSmall
                                    color: root.pageId === modelData.id ? Theme.accentSoft : (pageHover.containsMouse ? Theme.hover : "transparent")
                                    border.width: 1
                                    border.color: root.pageId === modelData.id ? Theme.accentBorder : "transparent"

                                    Rectangle {
                                        visible: root.pageId === modelData.id
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 2
                                        height: Theme.dp(16)
                                        radius: 1
                                        color: Theme.accent
                                    }

                                    Row {
                                        anchors.left: parent.left
                                        anchors.leftMargin: Theme.dp(8)
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: Theme.dp(7)

                                        IconImage {
                                            anchors.verticalCenter: parent.verticalCenter
                                            implicitSize: Theme.dp(13)
                                            source: Quickshell.iconPath(modelData.icon + "-symbolic", modelData.icon)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            color: root.pageId === modelData.id ? Theme.accent : Theme.fg
                                            font.family: Theme.bodyFont
                                            font.pixelSize: Theme.fs(9)
                                            elide: Text.ElideRight
                                            width: Theme.dp(154)
                                        }
                                    }

                                    MouseArea {
                                        id: pageHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Onyx.settingsPage = modelData.id;
                                            Settings.set("settingsPage", modelData.id);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: Theme.border }

                    Rectangle {
                        width: parent.width
                        height: Theme.dp(32)
                        radius: Theme.radiusSmall
                        color: closeHover.containsMouse ? Theme.hover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "Close settings"
                            color: Theme.muted
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(9)
                        }

                        MouseArea {
                            id: closeHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Onyx.closePanels();
                                if (root.standalone)
                                    Qt.quit();
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.border
            }

            Loader {
                width: parent.width - Theme.dp(225)
                height: parent.height
                source: "pages/" + root.pageId + ".qml"
            }
        }
    }
}
