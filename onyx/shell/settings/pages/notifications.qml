import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    title: "Notifications"
    subtitle: "Popups, history and per-application behavior."

    ToggleRow {
        width: parent.width
        label: "Do not disturb"
        description: "Silence popups and keep notifications in history"
        checked: Settings.notificationsDnd
        onToggled: (value) => {
            Settings.set("notificationsDnd", value);
            Notifications.dnd = value;
        }
    }

    ChoiceRow {
        width: parent.width
        label: "Popup position"
        options: [
            { "value": "top-right", "label": "Top right" },
            { "value": "top-left", "label": "Top left" },
            { "value": "bottom-right", "label": "Bottom right" },
            { "value": "bottom-left", "label": "Bottom left" }
        ]
        value: Settings.notificationsPosition
        onSelected: (value) => Settings.set("notificationsPosition", value)
    }

    SliderRow {
        width: parent.width
        label: "Popup timeout"
        value: Settings.notificationsTimeout
        from: 2
        to: 20
        suffix: "s"
        onMoved: (value) => Settings.set("notificationsTimeout", Math.round(value))
    }

    SliderRow {
        width: parent.width
        label: "History limit"
        value: Settings.notificationsMaxHistory
        from: 10
        to: 200
        suffix: ""
        onMoved: (value) => Settings.set("notificationsMaxHistory", Math.round(value))
    }

    ToggleRow {
        width: parent.width
        label: "Group by application"
        description: "Merge repeated notifications from the same app"
        checked: Settings.notificationsGrouping
        onToggled: (value) => Settings.set("notificationsGrouping", value)
    }

    ToggleRow {
        width: parent.width
        label: "Silence in fullscreen"
        description: "Suppress popups while a fullscreen window is focused"
        checked: Settings.notificationsDndFullscreen
        onToggled: (value) => Settings.set("notificationsDndFullscreen", value)
    }

    Text {
        text: "Muted applications"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: Settings.notificationsMutedApps || []

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Text {
                width: parent.width - Theme.dp(70)
                text: modelData
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: Theme.dp(62)
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: removeHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "Unmute"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }

                MouseArea {
                    id: removeHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.toggleMuted(modelData)
                }
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Mute application"
        placeholder: "Application name"
        onEdited: (value) => {
            if (value.trim().length > 0 && !Settings.isMuted(value.trim()))
                Settings.toggleMuted(value.trim());
        }
    }

    ActionRow {
        width: parent.width
        label: "Send test notification"
        description: "Check popup appearance and actions"
        buttonText: "Send"
        onClicked: Quickshell.execDetached(["notify-send", "Onyx", "This is a test notification"])
    }

    ActionRow {
        width: parent.width
        label: "Clear history"
        description: "Remove all stored notifications"
        buttonText: "Clear"
        onClicked: Notifications.clear()
    }
}
