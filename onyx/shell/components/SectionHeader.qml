import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property string detail: ""
    implicitHeight: Math.max(labelText.implicitHeight, detailText.implicitHeight) + Theme.dp(2)

    Text {
        id: labelText

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: String(root.label).toUpperCase()
        color: Theme.muted
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(8)
        font.letterSpacing: 1.3
        font.weight: Font.Medium
    }

    Rectangle {
        anchors.left: labelText.right
        anchors.leftMargin: Theme.dp(9)
        anchors.right: detailText.visible ? detailText.left : parent.right
        anchors.rightMargin: detailText.visible ? Theme.dp(9) : 0
        anchors.verticalCenter: labelText.verticalCenter
        height: 1
        color: Theme.border
        opacity: 0.75
    }

    Text {
        id: detailText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.detail !== ""
        text: root.detail
        color: Theme.muted
        opacity: 0.7
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(8)
    }
}
