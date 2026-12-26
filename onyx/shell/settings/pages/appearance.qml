import QtQuick
import "../controls"
import qs

PageShell {
    title: "Appearance"
    subtitle: "Theme, spacing, motion and visual density."

    Text {
        text: "Theme"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Row {
        width: parent.width
        spacing: Theme.dp(8)

        Repeater {
            model: [
                { "id": "obsidian", "color": "#d7dde5", "label": "Obsidian" },
                { "id": "ruby", "color": "#e5484d", "label": "Ruby" },
                { "id": "purple", "color": "#a78bfa", "label": "Purple" },
                { "id": "cream", "color": "#8a5a2b", "label": "Cream" },
                { "id": "titanium", "color": "#9aa7b5", "label": "Titanium" }
            ]

            Rectangle {
                width: (parent.width - Theme.dp(32)) / 5
                height: Theme.dp(64)
                radius: Theme.radius
                color: Settings.theme === modelData.id ? Theme.surfaceHigh : Theme.surfaceAlt
                border.width: 1
                border.color: Settings.theme === modelData.id ? Theme.accent : Theme.border

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.dp(5)

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Theme.dp(20)
                        height: Theme.dp(20)
                        radius: width / 2
                        color: modelData.color
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(8)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.setTheme(modelData.id)
                }
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Accent override"
        value: Settings.accent
        placeholder: "Leave empty for theme accent (#rrggbb)"
        onEdited: (value) => {
            if (value.length === 0 || /^#[0-9a-fA-F]{6}$/.test(value))
                Settings.setAccent(value);
        }
    }

    ChoiceRow {
        width: parent.width
        label: "Performance mode"
        options: [
            { "value": "balanced", "label": "Balanced" },
            { "value": "visual", "label": "Visual" },
            { "value": "minimal", "label": "Minimal" },
            { "value": "gaming", "label": "Gaming" }
        ]
        value: Settings.mode
        onSelected: (value) => Settings.setMode(value)
    }

    SliderRow {
        width: parent.width
        label: "Interface scale"
        icon: "preferences-desktop-display"
        value: Settings.uiScale * 100
        from: 75
        to: 150
        onMoved: (value) => Settings.set("uiScale", value / 100)
    }

    SliderRow {
        width: parent.width
        label: "Font scale"
        icon: "preferences-desktop-font"
        value: Settings.fontScale * 100
        from: 85
        to: 135
        onMoved: (value) => Settings.set("fontScale", value / 100)
    }

    SliderRow {
        width: parent.width
        label: "Corner radius"
        icon: "preferences-desktop-theme"
        value: Settings.cornerRadius
        from: 0
        to: 26
        suffix: "px"
        onMoved: (value) => Settings.set("cornerRadius", Math.round(value))
    }

    Text {
        text: "Motion"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    ToggleRow {
        width: parent.width
        label: "Animations"
        description: "Animate panels, widgets and indicators"
        checked: Settings.animations
        onToggled: (value) => Settings.set("animations", value)
    }

    SliderRow {
        width: parent.width
        label: "Animation speed"
        value: Settings.animationSpeed * 100
        from: 50
        to: 200
        onMoved: (value) => Settings.set("animationSpeed", value / 100)
    }

    ToggleRow {
        width: parent.width
        label: "Blur"
        description: "Use compositor blur behind surfaces when supported"
        checked: Settings.blur
        onToggled: (value) => Settings.set("blur", value)
    }

    SliderRow {
        width: parent.width
        label: "Panel opacity"
        value: Settings.opacity * 100
        from: 60
        to: 100
        onMoved: (value) => Settings.set("opacity", value / 100)
    }
}
