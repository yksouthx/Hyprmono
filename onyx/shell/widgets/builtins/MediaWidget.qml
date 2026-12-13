import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs

Item {
    id: root
    anchors.fill: parent

    readonly property var player: (Mpris.players.values || []).length > 0 ? Mpris.players.values[0] : null

    Column {
        anchors.fill: parent
        spacing: Theme.dp(8)
        visible: root.player !== null

        Text {
            text: "Now playing"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width
            spacing: Theme.dp(10)

            Rectangle {
                width: Theme.dp(56)
                height: Theme.dp(56)
                radius: Theme.radiusSmall
                color: Theme.surfaceHigh
                clip: true

                Image {
                    anchors.fill: parent
                    source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.dp(22)
                    source: Quickshell.iconPath("audio-x-generic-symbolic", "audio-x-generic")
                    visible: !root.player || !root.player.trackArtUrl
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(66)
                spacing: 2

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackTitle || "Unknown title") : ""
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackArtist || "") : ""
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackAlbum || "") : ""
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                    elide: Text.ElideRight
                }
            }
        }

        Row {
            width: parent.width
            spacing: Theme.dp(10)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(18)
                source: Quickshell.iconPath("media-skip-backward-symbolic", "media-skip-backward")
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.player && root.player.canGoPrevious)
                            root.player.previous();
                    }
                }
            }

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(24)
                source: Quickshell.iconPath(root.player && root.player.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", "media-playback-start")
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.player)
                            root.player.isPlaying = !root.player.isPlaying;
                    }
                }
            }

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(18)
                source: Quickshell.iconPath("media-skip-forward-symbolic", "media-skip-forward")
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.player && root.player.canGoNext)
                            root.player.next();
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.player === null
        text: "No media playing"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(11)
    }
}
