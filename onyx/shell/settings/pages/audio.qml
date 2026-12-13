import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../controls"
import qs

PageShell {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: root.sink ? root.sink.audio : null
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sourceAudio: root.source ? root.source.audio : null

    title: "Audio"
    subtitle: "PipeWire output and microphone state."

    InfoRow {
        width: parent.width
        label: "Output"
        value: root.sink ? (root.sink.description || root.sink.name || "Default output") : "No PipeWire sink"
        warning: root.sink === null
    }

    InfoRow {
        width: parent.width
        label: "Input"
        value: root.source ? (root.source.description || root.source.name || "Default source") : "No PipeWire source"
    }

    SliderRow {
        width: parent.width
        visible: root.audio !== null
        label: "Output volume"
        value: root.audio ? root.audio.volume * 100 : 0
        from: 0
        to: 100
        suffix: "%"
        onMoved: (value) => {
            if (root.audio)
                root.audio.volume = Math.max(0, Math.min(1, value / 100));
        }
    }

    ToggleRow {
        width: parent.width
        visible: root.audio !== null
        label: "Mute output"
        description: "Mute the default audio sink"
        checked: root.audio ? root.audio.muted : false
        onToggled: (value) => {
            if (root.audio)
                root.audio.muted = value;
        }
    }

    ToggleRow {
        width: parent.width
        visible: root.sourceAudio !== null
        label: "Mute microphone"
        description: "Mute the default audio source"
        checked: root.sourceAudio ? root.sourceAudio.muted : false
        onToggled: (value) => {
            if (root.sourceAudio)
                root.sourceAudio.muted = value;
        }
    }

    ActionRow {
        width: parent.width
        label: "Open audio mixer"
        description: "Use pavucontrol for per-application routing"
        buttonText: "Open"
        onClicked: Backend.action("open", null, "pavucontrol", null)
    }

    Text {
        width: parent.width
        visible: root.audio === null
        text: "PipeWire is not available. Install pipewire, wireplumber and pipewire-pulse, then restart the session."
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
