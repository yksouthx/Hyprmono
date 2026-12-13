import QtQuick
import qs

Rectangle {
    id: root

    property string label: ""

    implicitWidth: Math.max(Theme.dp(19), keyText.implicitWidth + Theme.dp(10))
    implicitHeight: Theme.dp(19)
    radius: Math.max(3, Theme.radiusSmall * 0.7)
    color: Theme.surfaceAlt
    border.width: 1
    border.color: Theme.border

    Text {
        id: keyText

        anchors.centerIn: parent
        text: root.label
        color: Theme.muted
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(8)
    }
}
