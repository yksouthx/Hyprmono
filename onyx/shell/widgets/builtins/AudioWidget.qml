import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../settings/controls"
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)

        Text {
            text: "Audio"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width
            spacing: Theme.dp(8)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(26)
                source: Quickshell.iconPath(root.audio && root.audio.muted ? "audio-volume-muted" : "audio-volume-high", "audio-volume-high")
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(36)
                spacing: 1

                Text {
                    text: root.sink ? (root.sink.description || root.sink.name || "Output") : "No output"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(11)
                    elide: Text.ElideRight
                    width: parent.width
                }

                Text {
                    text: root.audio ? Math.round(root.audio.volume * 100) + "%" : "—"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(9)
                }
            }
        }

        SliderRow {
            width: parent.width
            label: ""
            value: root.audio ? root.audio.volume * 100 : 0
            onMoved: (value) => {
                if (root.audio)
                    root.audio.volume = value / 100;
            }
        }

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Rectangle {
                width: (parent.width - Theme.dp(6)) / 2
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: muteHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: root.audio && root.audio.muted ? "Unmute" : "Mute"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: muteHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.audio)
                            root.audio.muted = !root.audio.muted;
                    }
                }
            }

            Rectangle {
                width: (parent.width - Theme.dp(6)) / 2
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: mixerHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "Mixer"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: mixerHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["pavucontrol"])
                }
            }
        }
    }
}
