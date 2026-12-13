import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root

    property string icon: ""
    property string fallback: ""
    property string glyph: ""
    property bool active: false
    property bool danger: false
    property int size: Theme.dp(30)
    property int iconSize: Theme.dp(16)
    signal clicked()

    implicitWidth: root.size
    implicitHeight: root.size

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: {
            if (root.active)
                return root.danger ? Theme.withAlpha(Theme.danger, 0.16) : Theme.accentSoft;
            if (pointer.containsMouse)
                return root.danger ? Theme.withAlpha(Theme.danger, 0.12) : Theme.hover;
            return "transparent";
        }
        border.width: root.active ? 1 : 0
        border.color: root.danger ? Theme.withAlpha(Theme.danger, 0.5) : Theme.accentBorder

        Behavior on color {
            ColorAnimation { duration: Theme.durationFast }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.glyph !== ""
        text: root.glyph
        color: root.danger && pointer.containsMouse ? Theme.danger : Theme.fg
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(17)
    }

    IconImage {
        anchors.centerIn: parent
        visible: root.glyph === "" && root.icon !== ""
        implicitSize: root.iconSize
        source: Quickshell.iconPath(root.icon, root.fallback || root.icon)
        opacity: root.active ? 1 : 0.8
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
