import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "audio"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: root.sink ? root.sink.audio : null
    readonly property real volume: root.audio ? root.audio.volume : 0
    readonly property bool muted: root.audio ? root.audio.muted : false
    readonly property string icon: root.muted || root.volume <= 0.001
        ? "audio-volume-muted-symbolic"
        : (root.volume < 0.34 ? "audio-volume-low-symbolic" : (root.volume < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"))

    implicitWidth: Theme.dp(86)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.dp(3)
        radius: Theme.radiusSmall
        color: hover.containsMouse ? Theme.hover : "transparent"

        Row {
            anchors.centerIn: parent
            spacing: Theme.dp(4)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.dp(16)
                source: Quickshell.iconPath(root.icon, "audio-volume-medium")
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.muted ? "muted" : Math.round(root.volume * 100) + "%"
                color: root.muted ? Theme.muted : Theme.fg
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(9)
            }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onWheel: (wheel) => {
            if (!root.audio)
                return ;

            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + step));
        }
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton)
                Onyx.openPanel("control");
            else if (root.audio)
                root.audio.muted = !root.audio.muted;
        }
    }
}
