import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PanelWindow {
    id: root

    readonly property bool bottom: String(Settings.notificationsPosition).indexOf("bottom") === 0
    readonly property bool left: String(Settings.notificationsPosition).indexOf("left") !== -1
    anchors {
        top: !root.bottom
        bottom: root.bottom
        left: root.left
        right: !root.left
    }
    margins {
        top: root.bottom ? 0 : Theme.dp(8) + Theme.barHeight
        bottom: root.bottom ? Theme.dp(8) + Theme.barHeight : 0
        left: root.left ? Theme.dp(8) : 0
        right: root.left ? 0 : Theme.dp(8)
    }
    implicitWidth: Theme.dp(390)
    implicitHeight: column.implicitHeight
    color: "transparent"
    visible: Notifications.popups.length > 0 && !Notifications.silenced && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-notification-popup"

    Column {
        id: column

        width: parent.width
        spacing: Theme.dp(8)

        Repeater {
            model: Notifications.popups.slice(0, 4)

            Item {
                width: column.width
                height: card.implicitHeight

                NotificationCard {
                    id: card
                    width: parent.width
                    notification: modelData
                    compact: true
                }

                Timer {
                    interval: Math.max(2, Settings.notificationsTimeout || 6) * 1000
                    running: true
                    onTriggered: Notifications.dismissPopup(modelData)
                }

                MouseArea {
                    z: -1
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onClicked: {
                        Onyx.openPanel("notifications");
                        Notifications.dismissPopup(modelData);
                    }
                }
            }
        }
    }
}
