import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var items: SystemTray.items.values || []

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)

        Text {
            text: "Tray"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Grid {
            width: parent.width
            columns: 4
            spacing: Theme.dp(6)

            Repeater {
                model: root.items

                Rectangle {
                    width: (parent.width - Theme.dp(18)) / 4
                    height: Theme.dp(38)
                    radius: Theme.radiusSmall
                    color: trayHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: Theme.dp(18)
                        source: modelData.icon || ""
                    }

                    MouseArea {
                        id: trayHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            const menuClick = mouse.button === Qt.RightButton
                                || (mouse.button === Qt.LeftButton && modelData.onlyMenu);
                            if (menuClick && modelData.hasMenu) {
                                const window = root.Window.window;
                                const point = mapToItem(window.contentItem, mouse.x, mouse.y);
                                modelData.display(window, point.x, point.y);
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

        Text {
            visible: root.items.length === 0
            text: "No tray items"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
        }
    }
}
