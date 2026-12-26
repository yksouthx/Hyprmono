import QtQuick
import "../controls"
import qs

PageShell {
    id: root

    title: "Performance"
    subtitle: "Tune effects and sampling for the target Intel UHD 620 class hardware."

    ChoiceRow {
        width: parent.width
        label: "ONYX profile"
        options: [
            { "value": "balanced", "label": "Balanced" },
            { "value": "visual", "label": "Visual" },
            { "value": "minimal", "label": "Minimal" },
            { "value": "gaming", "label": "Gaming" }
        ]
        value: Settings.mode
        onSelected: (value) => Settings.setMode(value)
    }

    Text {
        width: parent.width
        text: "Balanced keeps sampling at 1 s. Visual may sample faster and allows more motion. Minimal turns off compositor animations, blur and the audio visualizer and samples half as often. Gaming slows sampling and suppresses effects while a matching fullscreen game is focused."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    SliderRow {
        width: parent.width
        label: "Sample interval"
        value: Settings.sampleIntervalMs
        from: 250
        to: 3000
        step: 50
        suffix: "ms"
        onMoved: (value) => Settings.set("sampleIntervalMs", Math.round(value))
    }

    ToggleRow {
        width: parent.width
        label: "Animations"
        description: "Lightweight transitions in the shell"
        checked: Settings.animations
        onToggled: (value) => Settings.set("animations", value)
    }

    SliderRow {
        width: parent.width
        label: "Animation speed"
        value: Settings.animationSpeed * 100
        from: 50
        to: 200
        suffix: "%"
        onMoved: (value) => Settings.set("animationSpeed", value / 100)
    }

    ToggleRow {
        width: parent.width
        label: "Compositor blur"
        description: "Disable first if the compositor drops frames"
        checked: Settings.blur
        onToggled: (value) => Settings.set("blur", value)
    }

    SliderRow {
        width: parent.width
        label: "Panel opacity"
        value: Settings.opacity * 100
        from: 60
        to: 100
        suffix: "%"
        onMoved: (value) => Settings.set("opacity", value / 100)
    }

    InfoRow {
        width: parent.width
        label: "Backend CPU load"
        value: Math.round(Backend.system.cpu.total_percent || 0) + "%"
    }

    InfoRow {
        width: parent.width
        label: "Memory"
        value: Math.round(Backend.system.memory.percent || 0) + "%"
    }

    ActionRow {
        width: parent.width
        label: "Open Gaming Mode"
        description: "Manage automatic game detection and window classes"
        buttonText: "Open"
        onClicked: {
            Onyx.settingsPage = "gaming";
            Settings.set("settingsPage", "gaming");
        }
    }
}
