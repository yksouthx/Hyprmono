import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import qs

PanelWindow {
    id: root

    readonly property bool barBottom: Settings.barPosition === "bottom"
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins {
        top: root.barBottom ? Theme.dp(8) : Theme.dp(8) + Theme.barHeight
        right: Theme.dp(8)
        bottom: root.barBottom ? Theme.dp(8) + Theme.barHeight : Theme.dp(8)
    }
    implicitWidth: Theme.dp(390)
    color: "transparent"
    visible: Onyx.panel === "notifications" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-notifications"

    PanelSurface {
        anchors.fill: parent
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(12)
            spacing: Theme.dp(10)

            Row {
                id: headerRow

                width: parent.width
                spacing: Theme.dp(8)

                Column {
                    width: parent.width - Theme.dp(116)
                    spacing: 2

                    Text {
                        text: "ONYX / HISTORY"
                        color: Theme.accent
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                        font.letterSpacing: 1.4
                    }

                    Text {
                        text: "Notifications"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(15)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: Notifications.count + " in history"
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }
                }

                IconButton {
                    icon: Notifications.dnd ? "notifications-disabled-symbolic" : "notifications-symbolic"
                    fallback: "notifications"
                    active: Notifications.dnd
                    onClicked: Notifications.toggleDnd()
                }

                IconButton {
                    icon: "edit-clear-symbolic"
                    fallback: "edit-clear"
                    onClicked: Notifications.clear()
                }

                IconButton {
                    glyph: "×"
                    danger: true
                    onClicked: Onyx.closePanels()
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            ListView {
                id: list

                width: parent.width
                height: parent.height - headerRow.height - Theme.dp(22)
                clip: true
                model: Settings.notificationsGrouping ? Notifications.groupedHistory : Notifications.history
                spacing: Theme.dp(8)
                boundsBehavior: Flickable.StopAtBounds

                delegate: NotificationCard {
                    width: list.width
                    notification: Settings.notificationsGrouping ? modelData.latest : modelData
                    groupCount: Settings.notificationsGrouping ? modelData.count : 1
                    compact: false
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.dp(8)
                    visible: Notifications.count === 0

                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitSize: Theme.dp(28)
                        opacity: 0.45
                        source: Quickshell.iconPath("notifications-symbolic", "notifications")
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Quiet for now"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(12)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "New notifications will appear here"
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }
                }
            }
        }
    }
}
