import QtQuick
import "../controls"
import qs

PageShell {
    id: root

    property string profileName: ""
    property string error: ""

    title: "Profiles"
    subtitle: "Save and switch complete ONYX user configuration profiles."

    Component.onCompleted: Backend.requestProfiles()

    InfoRow {
        width: parent.width
        label: "Active profile"
        value: Settings.theme + " · " + Settings.mode + " · " + Settings.barLayout
    }

    Repeater {
        model: Backend.profiles || []

        Row {
            width: parent.width
            height: Theme.dp(36)
            spacing: Theme.dp(6)

            Rectangle {
                width: parent.width - Theme.dp(130)
                height: Theme.dp(36)
                radius: Theme.radiusSmall
                color: Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.dp(9)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                }
            }

            Rectangle {
                width: Theme.dp(60)
                height: Theme.dp(36)
                radius: Theme.radiusSmall
                color: loadHover.containsMouse ? Theme.accentSoft : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "Load"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: loadHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.loadProfile(modelData)
                }
            }

            Rectangle {
                width: Theme.dp(58)
                height: Theme.dp(36)
                radius: Theme.radiusSmall
                color: deleteHover.containsMouse ? Theme.withAlpha(Theme.danger, 0.16) : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.withAlpha(Theme.danger, 0.4)

                Text {
                    anchors.centerIn: parent
                    text: "Delete"
                    color: Theme.danger
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }

                MouseArea {
                    id: deleteHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.deleteProfile(modelData)
                }
            }
        }
    }

    Text {
        width: parent.width
        visible: (Backend.profiles || []).length === 0
        text: "No saved profiles yet. Save the current configuration to create one."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    TextFieldRow {
        width: parent.width
        label: "New profile"
        value: root.profileName
        placeholder: "Profile name"
        onEdited: (value) => root.profileName = value.trim()
    }

    ActionRow {
        width: parent.width
        label: "Save current configuration"
        description: "Copy shell.json into ~/.config/onyx/profiles"
        buttonText: "Save"
        onClicked: {
            if (root.profileName.length === 0) {
                root.error = "Enter a profile name.";
                return ;
            }
            root.error = "";
            Settings.saveProfile(root.profileName);
            refreshTimer.restart();
        }
    }

    Text {
        width: parent.width
        visible: root.error !== ""
        text: root.error
        color: Theme.danger
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
    }

    Text {
        width: parent.width
        text: "Profiles contain shell appearance, bar, widget and notification settings. Theme and performance selections are also written to onyx-core configuration."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Timer {
        id: refreshTimer
        interval: 350
        onTriggered: Backend.requestProfiles()
    }
}
