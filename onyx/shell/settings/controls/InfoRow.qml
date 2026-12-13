import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property string value: ""
    property bool warning: false
    implicitHeight: Theme.dp(30)

    Text {
        width: Theme.dp(150)
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(10)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.dp(150)
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: root.warning ? Theme.warning : Theme.fg
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(10)
        elide: Text.ElideRight
    }
}
