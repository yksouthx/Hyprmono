import Quickshell
import QtQuick
import "../controls"
import qs

PageShell {
    title: "Dynamic Island"
    subtitle: "The center of the pill bar: media playback or your ONYX profile."

    ToggleRow {
        width: parent.width
        label: "Enable Dynamic Island"
        description: "Show the center island in the pill layout"
        checked: Settings.islandEnabled
        onToggled: (value) => Settings.set("islandEnabled", value)
    }

    ToggleRow {
        width: parent.width
        label: "Media state"
        description: "Show the active MPRIS player with artwork and transport controls"
        checked: Settings.islandShowMedia
        onToggled: (value) => Settings.set("islandShowMedia", value)
    }

    ToggleRow {
        width: parent.width
        label: "Profile state"
        description: "Show user, current ONYX profile and system status when idle"
        checked: Settings.islandShowProfile
        onToggled: (value) => Settings.set("islandShowProfile", value)
    }

    SliderRow {
        width: parent.width
        label: "Profile width"
        value: Settings.islandWidth
        from: 180
        to: 420
        suffix: "px"
        onMoved: (value) => Settings.set("islandWidth", Math.round(value))
    }

    Rectangle {
        width: parent.width
        height: Theme.dp(112)
        radius: Theme.radius
        color: Theme.surfaceAlt
        border.width: 1
        border.color: Theme.border

        Column {
            anchors.centerIn: parent
            spacing: Theme.dp(7)

            Rectangle {
                width: Theme.dp(210)
                height: Theme.dp(38)
                radius: height / 2
                color: Theme.panel
                border.width: 1
                border.color: Theme.accentBorder

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.dp(8)

                    Rectangle {
                        width: Theme.dp(22)
                        height: Theme.dp(22)
                        radius: width / 2
                        color: Theme.accentSoft
                        border.width: 1
                        border.color: Theme.accentBorder

                        Text {
                            anchors.centerIn: parent
                            text: (Quickshell.env("USER") || "U").substring(0, 1).toUpperCase()
                            color: Theme.accent
                            font.family: Theme.monoFont
                            font.pixelSize: Theme.fs(9)
                        }
                    }

                    Text {
                        text: Quickshell.env("USER") || "ONYX user"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(10)
                    }

                    Text {
                        text: Settings.mode
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                    }
                }
            }

            Text {
                text: "Click the island to open the profile menu"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(8)
            }
        }
    }

    Text {
        width: parent.width
        text: "Media state is event-driven through MPRIS. The island does not poll a media player, and the optional CAVA visualizer only runs while media is playing."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
