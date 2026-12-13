import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root

    property string label: ""
    property string icon: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string suffix: "%"
    property real dragValue: value
    signal moved(real value)

    implicitHeight: Theme.dp(42)

    onValueChanged: root.dragValue = root.value

    IconImage {
        id: iconItem

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: Theme.dp(16)
        source: root.icon ? Quickshell.iconPath(root.icon, "") : ""
        visible: root.icon !== ""
    }

    Text {
        id: labelItem

        anchors.left: iconItem.visible ? iconItem.right : parent.left
        anchors.leftMargin: iconItem.visible ? Theme.dp(8) : 0
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(92)
        text: root.label
        color: Theme.fg
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(11)
        elide: Text.ElideRight
    }

    Item {
        id: trackArea

        anchors.left: labelItem.right
        anchors.leftMargin: Theme.dp(8)
        anchors.right: valueText.left
        anchors.rightMargin: Theme.dp(10)
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.dp(22)

        Rectangle {
            id: track

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Theme.dp(4)
            radius: height / 2
            color: Theme.surfaceHigh

            Rectangle {
                width: track.width * Math.max(0, Math.min(1, (root.dragValue - root.from) / Math.max(0.0001, root.to - root.from)))
                height: parent.height
                radius: height / 2
                color: Theme.accent
            }

            Rectangle {
                x: Math.max(0, Math.min(track.width - width, track.width * ((root.dragValue - root.from) / Math.max(0.0001, root.to - root.from)) - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.dp(14)
                height: Theme.dp(14)
                radius: width / 2
                color: Theme.fg
                border.width: 2
                border.color: Theme.accent

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + Theme.dp(6)
                    height: width
                    radius: width / 2
                    color: Theme.accentSoft
                    z: -1
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: (mouse) => root.update(mouse.x)
            onPositionChanged: (mouse) => {
                if (pressed)
                    root.update(mouse.x);
            }
            onReleased: root.moved(root.dragValue)
        }
    }

    Text {
        id: valueText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(44)
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.dragValue) + root.suffix
        color: Theme.muted
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(10)
    }

    function update(x) {
        const ratio = Math.max(0, Math.min(1, x / Math.max(1, trackArea.width)));
        let next = root.from + ratio * (root.to - root.from);
        if (root.step > 0)
            next = Math.round(next / root.step) * root.step;
        root.dragValue = Math.max(root.from, Math.min(root.to, next));
    }
}
