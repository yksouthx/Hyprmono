import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null

    readonly property var player: {
        const players = Mpris.players.values || [];
        return players.find((candidate) => candidate.isPlaying) || players[0] || null;
    }
    readonly property bool mediaState: Settings.islandShowMedia === true
        && root.player !== null
        && root.player.isPlaying === true
    readonly property bool profileState: Settings.islandShowProfile === true
        && !root.mediaState
    readonly property bool shown: Settings.islandEnabled === true
        && (root.mediaState || root.profileState)
    readonly property var bars: (Cava.levels || []).slice(0, 6)
    readonly property real progress: root.player && root.player.length > 0
        ? Math.max(0, Math.min(1, root.player.position / root.player.length))
        : 0
    property bool cavaHeld: false

    implicitWidth: root.shown
        ? (root.mediaState
            ? Math.max(Theme.dp(220), Math.min(Theme.dp(420), Settings.islandWidth + Theme.dp(36)))
            : Math.max(Theme.dp(176), Math.min(Theme.dp(320), Settings.islandWidth - Theme.dp(24))))
        : 0
    implicitHeight: Theme.barHeight
    visible: root.shown
    opacity: root.shown ? 1 : 0

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Onyx.reducedMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Onyx.reducedMotion ? 0 : 120
        }
    }

    onMediaStateChanged: root.updateCava()
    Component.onCompleted: root.updateCava()
    Component.onDestruction: {
        if (root.cavaHeld) {
            Cava.release();
            root.cavaHeld = false;
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.mediaState && root.player !== null
        onTriggered: {
            if (root.player)
                root.player.positionChanged();
        }
    }

    function updateCava() {
        if (root.mediaState && Settings.cavaEnabled === true && !root.cavaHeld) {
            root.cavaHeld = true;
            Cava.hold();
        } else if (!root.mediaState && root.cavaHeld) {
            root.cavaHeld = false;
            Cava.release();
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: height / 2
        color: Theme.panel
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.withAlpha(Theme.surfaceHigh, Theme.panelOpacity) }
            GradientStop { position: 1.0; color: Theme.panel }
        }
        border.width: 1
        border.color: root.mediaState ? Theme.accentBorder : Theme.border
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 1
            height: 1
            color: Theme.hairline
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(8)
            anchors.rightMargin: Theme.dp(8)
            anchors.topMargin: Theme.dp(3)
            anchors.bottomMargin: Theme.dp(3)
            spacing: Theme.dp(7)
            visible: root.mediaState

            Rectangle {
                width: Theme.dp(22)
                height: Theme.dp(22)
                radius: Theme.radiusSmall
                color: Theme.surfaceHigh
                anchors.verticalCenter: parent.verticalCenter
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
                width: parent.width - Theme.dp(112)
                spacing: 0

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackTitle || "Unknown title") : ""
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackArtist || "Unknown artist") : ""
                    color: Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                    elide: Text.ElideRight
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.dp(2)

                IconImage {
                    implicitSize: Theme.dp(13)
                    source: Quickshell.iconPath("media-skip-backward-symbolic", "media-skip-backward")
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                    }
                }

                IconImage {
                    implicitSize: Theme.dp(16)
                    source: Quickshell.iconPath(root.player && root.player.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", "media-playback-start")
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player) root.player.isPlaying = !root.player.isPlaying
                    }
                }

                IconImage {
                    implicitSize: Theme.dp(13)
                    source: Quickshell.iconPath("media-skip-forward-symbolic", "media-skip-forward")
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player && root.player.canGoNext) root.player.next()
                    }
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                visible: Cava.active && root.bars.length > 0

                Repeater {
                    model: 6

                    Rectangle {
                        width: 2
                        height: Theme.dp(3 + (root.bars[index] || 0) * 11)
                        radius: 1
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: 0.8
                    }
                }
            }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(9)
            anchors.rightMargin: Theme.dp(9)
            anchors.topMargin: Theme.dp(3)
            anchors.bottomMargin: Theme.dp(3)
            spacing: Theme.dp(7)
            visible: root.profileState

            Rectangle {
                width: Theme.dp(22)
                height: Theme.dp(22)
                radius: width / 2
                color: Theme.accentSoft
                border.width: 1
                border.color: Theme.accentBorder
                anchors.verticalCenter: parent.verticalCenter
                clip: true

                Image {
                    id: avatarImage
                    anchors.fill: parent
                    source: Quickshell.env("HOME") ? "file://" + Quickshell.env("HOME") + "/.face" : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    text: (Quickshell.env("USER") || "U").substring(0, 1).toUpperCase()
                    color: Theme.accent
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(10)
                    font.weight: Font.Bold
                    visible: avatarImage.status !== Image.Ready
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.dp(92)
                spacing: 0

                Text {
                    width: parent.width
                    text: Quickshell.env("USER") || "ONYX user"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: Settings.mode + " · " + Settings.theme
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                    elide: Text.ElideRight
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    text: Math.round(Backend.system.cpu.total_percent || 0) + "%"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    text: Math.round(Backend.system.memory.percent || 0) + "%"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
            }
        }

        Rectangle {
            visible: root.mediaState && root.player !== null && root.player.length > 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.dp(10)
            anchors.rightMargin: Theme.dp(10)
            anchors.bottomMargin: Theme.dp(3)
            height: 2
            radius: 1
            color: Theme.withAlpha(Theme.fg, 0.08)

            Rectangle {
                width: parent.width * root.progress
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.profileState)
                    Onyx.togglePanel("island");
            }
        }
    }
}
