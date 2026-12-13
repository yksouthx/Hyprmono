import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property string description: ""
    property bool checked: false
    signal toggled(bool checked)

    implicitHeight: Theme.dp(46)

    Column {
        anchors.left: parent.left
        anchors.right: toggle.left
        anchors.rightMargin: Theme.dp(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            text: root.label
            color: Theme.fg
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(12)
        }

        Text {
            visible: root.description !== ""
            text: root.description
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            elide: Text.ElideRight
            width: parent.width
        }
    }

    Rectangle {
        id: toggle

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(38)
        height: Theme.dp(22)
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.surfaceHigh
        border.width: 1
        border.color: root.checked ? Theme.accent : Theme.border

        Behavior on color {
            ColorAnimation { duration: Theme.durationFast }
        }

        Rectangle {
            x: root.checked ? parent.width - width - Theme.dp(3) : Theme.dp(3)
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.dp(16)
            height: Theme.dp(16)
            radius: width / 2
            color: root.checked ? Theme.onAccent : Theme.muted

            Behavior on x {
                NumberAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.checked)
        }
    }
}
