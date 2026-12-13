import QtQuick
import "../controls"
import qs

PageShell {
    title: "Control Center"
    subtitle: "Choose the quick tiles available in the ONYX control center."

    readonly property var tiles: [
        { "id": "wifi", "label": "Wi-Fi" },
        { "id": "bluetooth", "label": "Bluetooth" },
        { "id": "dnd", "label": "Do not disturb" },
        { "id": "gaming", "label": "Gaming mode" },
        { "id": "widgets", "label": "Desktop widgets" },
        { "id": "theme", "label": "Theme" },
        { "id": "lock", "label": "Lock session" },
        { "id": "settings", "label": "Settings" }
    ]

    Repeater {
        model: tiles

        ToggleRow {
            width: parent.width
            label: modelData.label
            checked: (Settings.controlCenterTiles || []).indexOf(modelData.id) !== -1
            onToggled: Settings.toggleControlCenterTile(modelData.id)
        }
    }

    ActionRow {
        width: parent.width
        label: "Open control center"
        description: "Preview the selected tiles and live system state"
        buttonText: "Open"
        onClicked: {
            Onyx.closePanels();
            Onyx.openPanel("control");
        }
    }

    Text {
        width: parent.width
        text: "Tiles use Quickshell services directly for Wi-Fi, Bluetooth, notifications, audio and power profiles. No duplicate daemon is started."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
