import QtQuick
import qs

Flickable {
    id: root

    property string title: ""
    property string subtitle: ""
    default property alias content: column.data

    anchors.fill: parent
    contentWidth: width
    contentHeight: column.implicitHeight + Theme.dp(48)
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column

        x: Theme.dp(28)
        y: Theme.dp(24)
        width: root.width - Theme.dp(56)
        spacing: Theme.dp(12)

        Text {
            text: "ONYX / SETTINGS"
            color: Theme.accent
            font.family: Theme.monoFont
            font.pixelSize: Theme.fs(8)
            font.letterSpacing: 1.4
        }

        Text {
            text: root.title
            color: Theme.fg
            font.family: Theme.displayFont
            font.pixelSize: Theme.fs(24)
            font.weight: Font.Light
            font.letterSpacing: 0.3
        }

        Text {
            visible: root.subtitle !== ""
            width: parent.width
            text: root.subtitle
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(10)
            wrapMode: Text.WordWrap
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.border
        }
    }
}
