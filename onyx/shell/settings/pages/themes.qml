import QtQuick
import "../controls"
import qs

PageShell {
    title: "Themes"
    subtitle: "Palette and accent identity. ONYX themes change color, not spacing."

    readonly property var themes: [
        { "id": "obsidian", "label": "Obsidian", "color": "#d7dde5", "note": "Neutral graphite" },
        { "id": "ruby", "label": "Ruby", "color": "#e5484d", "note": "Warm red signal" },
        { "id": "purple", "label": "Purple", "color": "#a78bfa", "note": "Cool violet" },
        { "id": "cream", "label": "Cream", "color": "#8a5a2b", "note": "Paper and amber" },
        { "id": "titanium", "label": "Titanium", "color": "#9aa7b5", "note": "Steel blue" }
    ]

    Repeater {
        model: themes

        Rectangle {
            width: parent.width
            height: Theme.dp(58)
            radius: Theme.radius
            color: Settings.theme === modelData.id ? Theme.accentSoft : Theme.surfaceAlt
            border.width: 1
            border.color: Settings.theme === modelData.id ? Theme.accentBorder : Theme.border

            Row {
                anchors.fill: parent
                anchors.margins: Theme.dp(11)
                spacing: Theme.dp(12)

                Rectangle {
                    width: Theme.dp(30)
                    height: Theme.dp(30)
                    radius: width / 2
                    color: modelData.color
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: modelData.label
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(11)
                    }

                    Text {
                        text: modelData.note
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(8)
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Settings.setTheme(modelData.id)
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Accent override"
        value: Settings.accent
        placeholder: "Empty for theme accent, or #rrggbb"
        onEdited: (value) => {
            if (value.length === 0 || /^#[0-9a-fA-F]{6}$/.test(value))
                Settings.setAccent(value);
        }
    }

    Text {
        width: parent.width
        text: "Theme changes are written to shell.json and onyx-core settings. Reopen Settings to verify the saved state."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
