import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "tray"

    readonly property var items: SystemTray.items.values || []

    implicitWidth: root.items.length === 0 ? 0 : Math.min(Theme.dp(160), Theme.dp(26) * root.items.length + Theme.dp(8))
    implicitHeight: Theme.barHeight
    visible: root.items.length > 0

    Row {
        anchors.centerIn: parent
        spacing: Theme.dp(2)

        Repeater {
            model: root.items

            Item {
                width: Theme.dp(24)
                height: Theme.dp(24)

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.dp(16)
                    source: modelData.icon || ""
                    asynchronous: true
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        const menuClick = mouse.button === Qt.RightButton
                            || (mouse.button === Qt.LeftButton && modelData.onlyMenu);
                        if (menuClick && modelData.hasMenu && root.hostWindow) {
                            const point = mapToItem(root.hostWindow.contentItem, mouse.x, mouse.y);
                            modelData.display(root.hostWindow, point.x, point.y);
                        } else if (mouse.button === Qt.MiddleButton) {
                            modelData.secondaryActivate();
                        } else {
                            modelData.activate();
                        }
                    }
                }
            }
        }
    }
}
