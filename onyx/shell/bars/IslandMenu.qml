import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import qs

PanelWindow {
    id: root

    property string pending: ""

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: Onyx.panel === "island" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-island-menu"

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim

        MouseArea {
            anchors.fill: parent
            onClicked: root.dismiss()
        }
    }

    PanelSurface {
        id: menu

        anchors.horizontalCenter: parent.horizontalCenter
        y: Settings.barPosition === "top"
            ? Theme.barHeight + Theme.dp(Settings.barMargin) + Theme.dp(6)
            : root.height - height - Theme.barHeight - Theme.dp(Settings.barMargin) - Theme.dp(6)
        width: Theme.dp(286)
        height: content.implicitHeight + Theme.dp(24)
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Column {
            id: content

            anchors.fill: parent
            anchors.margins: Theme.dp(12)
            spacing: Theme.dp(6)

            Row {
                width: parent.width
                spacing: Theme.dp(9)

                Rectangle {
                    width: Theme.dp(30)
                    height: Theme.dp(30)
                    radius: width / 2
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accentBorder

                    Text {
                        anchors.centerIn: parent
                        text: (Quickshell.env("USER") || "U").substring(0, 1).toUpperCase()
                        color: Theme.accent
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(12)
                        font.weight: Font.Bold
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        text: Quickshell.env("USER") || "ONYX user"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(12)
                    }

                    Text {
                        text: "ONYX · " + Settings.mode
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border }

            SectionHeader {
                width: parent.width
                label: "ONYX profile"
            }

            Row {
                width: parent.width
                spacing: Theme.dp(4)

                Repeater {
                    model: [
                        { "id": "balanced", "label": "Balanced" },
                        { "id": "visual", "label": "Visual" },
                        { "id": "minimal", "label": "Minimal" },
                        { "id": "gaming", "label": "Gaming" }
                    ]

                    Rectangle {
                        width: (parent.width - Theme.dp(12)) / 4
                        height: Theme.dp(28)
                        radius: Theme.radiusSmall
                        color: Settings.mode === modelData.id ? Theme.accentSoft : Theme.surfaceAlt
                        border.width: 1
                        border.color: Settings.mode === modelData.id ? Theme.accentBorder : Theme.border

                        Rectangle {
                            visible: Settings.mode === modelData.id
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 1
                            height: 1
                            radius: 1
                            color: Theme.accent
                            opacity: 0.7
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: Settings.mode === modelData.id ? Theme.accent : Theme.fg
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(9)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Settings.setMode(modelData.id);
                                root.pending = "";
                            }
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border }

            Repeater {
                model: [
                    { "id": "lock", "label": "Lock session", "icon": "system-lock-screen" },
                    { "id": "settings", "label": "Open Settings", "icon": "preferences-system" },
                    { "id": "logout", "label": "Log out", "icon": "system-log-out" },
                    { "id": "reboot", "label": "Restart", "icon": "system-reboot" },
                    { "id": "shutdown", "label": "Shut down", "icon": "system-shutdown" }
                ]

                Rectangle {
                    readonly property bool danger: modelData.id === "logout" || modelData.id === "reboot" || modelData.id === "shutdown"
                    width: parent.width
                    height: Theme.dp(34)
                    radius: Theme.radiusSmall
                    color: root.pending === modelData.id
                        ? Theme.withAlpha(Theme.danger, 0.2)
                        : (actionHover.containsMouse ? Theme.hover : "transparent")

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(9)
                        anchors.rightMargin: Theme.dp(9)
                        spacing: Theme.dp(8)

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: Theme.dp(14)
                            opacity: root.pending === modelData.id || danger ? 0.9 : 0.72
                            source: Quickshell.iconPath(modelData.icon + "-symbolic", modelData.icon)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - Theme.dp(24)
                            text: root.pending === modelData.id
                                ? "Click again to confirm"
                                : modelData.label
                            color: root.pending === modelData.id || danger ? Theme.danger : Theme.fg
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(10)
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: actionHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(modelData.id)
                    }
                }
            }

            Text {
                width: parent.width
                text: root.pending !== "" ? "This action changes your session. Confirm deliberately." : ""
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(8)
                wrapMode: Text.WordWrap
                visible: text !== ""
            }
        }
    }

    function activate(action) {
        if (action === "lock") {
            root.dismiss();
            Onyx.lock();
            return;
        }
        if (action === "settings") {
            root.dismiss();
            Onyx.openSettings(Settings.settingsPage || "general");
            return;
        }
        if (root.pending !== action) {
            root.pending = action;
            return;
        }
        root.pending = "";
        root.dismiss();
        Onyx.power(action);
    }

    function dismiss() {
        root.pending = "";
        Onyx.closePanels();
    }

    onVisibleChanged: {
        if (!visible)
            root.pending = "";
    }
}
