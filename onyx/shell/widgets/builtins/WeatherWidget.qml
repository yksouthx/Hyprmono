import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var weather: Backend.weather
    readonly property bool configured: (Settings.weatherLocation || "").length > 0 || (Math.abs(Settings.weatherLatitude) > 0.0001 && Math.abs(Settings.weatherLongitude) > 0.0001)

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)
        visible: root.configured

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Text {
                text: "Weather"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                font.weight: Font.DemiBold
            }

            Item { width: parent.width - Theme.dp(70); height: 1 }

            Rectangle {
                width: Theme.dp(24)
                height: Theme.dp(24)
                radius: Theme.radiusSmall
                color: refreshHover.containsMouse ? Theme.hover : "transparent"

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.dp(13)
                    source: Quickshell.iconPath("view-refresh-symbolic", "view-refresh")
                }

                MouseArea {
                    id: refreshHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Backend.refreshWeather()
                }
            }
        }

        Row {
            width: parent.width
            spacing: Theme.dp(10)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.weather && root.weather.temperature !== undefined ? Math.round(root.weather.temperature) + "°" : "—"
                color: Theme.fg
                font.family: Theme.displayFont
                font.pixelSize: Theme.fs(34)
                font.weight: Font.Light
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(76)
                spacing: 1

                Text {
                    width: parent.width
                    text: root.weather && root.weather.condition ? root.weather.condition : "Waiting for data"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(11)
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: Settings.weatherLocation
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.weather && root.weather.updated ? "Updated " + root.weather.updated : "Refresh to update"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                    elide: Text.ElideRight
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.dp(6)
        visible: !root.configured

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Weather"
            color: Theme.fg
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(12)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Set a location to show conditions"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.dp(90)
            height: Theme.dp(26)
            radius: Theme.radiusSmall
            color: setupHover.containsMouse ? Theme.hover : Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: "Configure"
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
            }

            MouseArea {
                id: setupHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Onyx.openSettings("weather")
            }
        }
    }
}
