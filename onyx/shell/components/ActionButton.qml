import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property string fallback: ""
    property bool primary: false
    property bool active: false
    signal clicked()

    implicitWidth: Math.max(Theme.dp(96), labelText.implicitWidth + (root.icon !== "" ? Theme.dp(38) : Theme.dp(24)))
    implicitHeight: Theme.dp(34)
    radius: Theme.radiusSmall
    color: root.primary ? Theme.accent : (root.active ? Theme.accentSoft : (pointer.containsMouse ? Theme.hover : Theme.surfaceAlt))
    border.width: 1
    border.color: root.primary ? Theme.accent : (root.active ? Theme.accentBorder : Theme.border)

    Row {
        anchors.centerIn: parent
        spacing: Theme.dp(7)

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            implicitSize: Theme.dp(14)
            source: Quickshell.iconPath(root.icon, root.fallback || root.icon)
            opacity: root.primary ? 0.9 : 0.8
        }

        Text {
            id: labelText

            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.primary ? Theme.onAccent : (root.active ? Theme.accent : Theme.fg)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(10)
            font.weight: root.primary ? Font.DemiBold : Font.Normal
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
