import QtQuick
import "../controls"
import qs

PageShell {
    id: root

    title: "Startup applications"
    subtitle: "Commands launched once when the ONYX shell starts."

    Repeater {
        model: Settings.startupApps || []

        Row {
            width: parent.width
            height: Theme.dp(34)
            spacing: Theme.dp(7)

            Rectangle {
                width: parent.width - Theme.dp(64)
                height: Theme.dp(34)
                radius: Theme.radiusSmall
                color: Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.dp(9)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.dp(18)
                    text: modelData
                    color: Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideMiddle
                }
            }

            Rectangle {
                width: Theme.dp(56)
                height: Theme.dp(34)
                radius: Theme.radiusSmall
                color: hover.containsMouse ? Theme.withAlpha(Theme.danger, 0.16) : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.withAlpha(Theme.danger, 0.4)

                Text {
                    anchors.centerIn: parent
                    text: "Remove"
                    color: Theme.danger
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.removeStartupApp(modelData)
                }
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Add command"
        placeholder: "e.g. /usr/bin/nextcloud --background"
        onEdited: (value) => Settings.addStartupApp(value.trim())
    }

    Text {
        width: parent.width
        visible: (Settings.startupApps || []).length === 0
        text: "No startup applications are configured. Commands run once when the shell starts, after Quickshell has loaded settings."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        width: parent.width
        text: "Commands are executed with /bin/sh. Only add commands you trust."
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
