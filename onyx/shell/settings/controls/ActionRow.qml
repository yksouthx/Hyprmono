import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property string description: ""
    property string buttonText: "Open"
    property bool danger: false
    signal clicked()

    implicitHeight: Theme.dp(46)

    Column {
        anchors.left: parent.left
        anchors.right: button.left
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
        id: button

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: buttonLabel.implicitWidth + Theme.dp(22)
        height: Theme.dp(30)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? (root.danger ? Theme.withAlpha(Theme.danger, 0.18) : Theme.hover) : Theme.surfaceAlt
        border.width: 1
        border.color: root.danger ? Theme.withAlpha(Theme.danger, 0.5) : Theme.border

        Behavior on color {
            ColorAnimation { duration: Theme.durationFast }
        }

        Text {
            id: buttonLabel
            anchors.centerIn: parent
            text: root.buttonText
            color: root.danger ? Theme.danger : Theme.fg
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(10)
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}
