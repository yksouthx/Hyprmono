import QtQuick
import qs

Item {
    id: root
    anchors.fill: parent

    property date now: new Date()
    property int monthOffset: 0
    readonly property var shown: new Date(root.now.getFullYear(), root.now.getMonth() + root.monthOffset, 1)
    readonly property int daysInMonth: new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 0).getDate()
    readonly property int firstWeekday: (root.shown.getDay() + 6) % 7

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Column {
        anchors.fill: parent
        spacing: Theme.dp(6)

        Row {
            width: parent.width
            spacing: Theme.dp(4)

            Text {
                width: parent.width - Theme.dp(52)
                text: Qt.formatDateTime(root.shown, "MMMM yyyy")
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(11)
                font.weight: Font.Medium
            }

            Rectangle {
                width: Theme.dp(22)
                height: Theme.dp(22)
                radius: Theme.radiusSmall
                color: prevHover.containsMouse ? Theme.hover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: Theme.muted
                    font.pixelSize: Theme.fs(14)
                }

                MouseArea {
                    id: prevHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.monthOffset--
                }
            }

            Rectangle {
                width: Theme.dp(22)
                height: Theme.dp(22)
                radius: Theme.radiusSmall
                color: nextHover.containsMouse ? Theme.hover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "›"
                    color: Theme.muted
                    font.pixelSize: Theme.fs(14)
                }

                MouseArea {
                    id: nextHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.monthOffset++
                }
            }
        }

        Grid {
            width: parent.width
            columns: 7
            spacing: 1

            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]

                Text {
                    width: (parent.width - Theme.dp(6)) / 7
                    height: Theme.dp(16)
                    text: modelData
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Repeater {
                model: root.firstWeekday + root.daysInMonth

                Rectangle {
                    readonly property int day: index - root.firstWeekday + 1
                    readonly property bool isToday: root.monthOffset === 0 && day === root.now.getDate()

                    width: (parent.width - Theme.dp(6)) / 7
                    height: Theme.dp(20)
                    radius: Theme.radiusSmall
                    color: isToday ? Theme.accent : "transparent"

                    Text {
                        anchors.centerIn: parent
                        visible: parent.day >= 1
                        text: parent.day >= 1 ? parent.day : ""
                        color: parent.isToday ? Theme.onAccent : Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                    }
                }
            }
        }
    }
}
