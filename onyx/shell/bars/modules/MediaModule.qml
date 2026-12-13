import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "media"

    readonly property var player: (Mpris.players.values || []).length > 0 ? Mpris.players.values[0] : null
    readonly property bool hasPlayer: root.player !== null
    readonly property bool playing: root.player ? root.player.isPlaying : false

    implicitWidth: Theme.dp(230)
    implicitHeight: Theme.barHeight
    visible: root.hasPlayer

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.dp(8)
            anchors.right: controls.left
            anchors.rightMargin: Theme.dp(6)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.dp(7)

            Rectangle {
                width: Theme.dp(20)
                height: Theme.dp(20)
                radius: Theme.radiusSmall
                color: Theme.surfaceAlt
                clip: true

                Image {
                    anchors.fill: parent
                    source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: source !== ""
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.dp(12)
                    source: Quickshell.iconPath("audio-x-generic-symbolic", "audio-x-generic")
                    visible: !root.player || !root.player.trackArtUrl
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(28)
                spacing: 0

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(11)
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackArtist || "Unknown artist") : "Open a media player"
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideRight
                }
            }
        }

        Row {
            id: controls

            anchors.right: parent.right
            anchors.rightMargin: Theme.dp(6)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.dp(2)

            IconImage {
                implicitSize: Theme.dp(14)
                source: Quickshell.iconPath(root.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", "media-playback-start")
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
                implicitSize: Theme.dp(14)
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

    MouseArea {
        id: hover
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Onyx.toggleDashboard()
    }
}
