import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var pinned: (Settings.launcherPinned || []).map((id) => {
        const entryId = String(id).replace("app:", "");
        return DesktopEntries.applications.values.find((entry) => {
            return entry.id === entryId;
        });
    }).filter((entry) => {
        return entry !== undefined;
    })
    readonly property var entries: root.pinned.length > 0 ? root.pinned.slice(0, 9) : DesktopEntries.applications.values.filter((entry) => {
        return !entry.noDisplay;
    }).slice(0, 9)

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)

        Row {
            width: parent.width

            Text {
                text: "Applications"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                font.weight: Font.DemiBold
            }

            Item { width: parent.width - Theme.dp(90); height: 1 }

            Rectangle {
                width: Theme.dp(78)
                height: Theme.dp(22)
                radius: Theme.radiusSmall
                color: allHover.containsMouse ? Theme.hover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "Open launcher"
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }

                MouseArea {
                    id: allHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Onyx.toggleLauncher()
                }
            }
        }

        Grid {
            width: parent.width
            columns: 3
            spacing: Theme.dp(6)

            Repeater {
                model: root.entries

                Rectangle {
                    width: (parent.width - Theme.dp(12)) / 3
                    height: Theme.dp(58)
                    radius: Theme.radiusSmall
                    color: appHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.dp(3)
                        width: parent.width - Theme.dp(8)

                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitSize: Theme.dp(22)
                            source: Quickshell.iconPath(modelData.icon || "application-x-executable", "application-x-executable")
                        }

                        Text {
                            width: parent.width
                            text: modelData.name
                            color: Theme.fg
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(8)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: appHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            modelData.execute();
                            Settings.addLauncherHistory("app:" + modelData.id);
                        }
                    }
                }
            }
        }
    }
}
