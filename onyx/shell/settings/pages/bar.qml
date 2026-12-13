import QtQuick
import "../controls"
import qs

PageShell {
    id: root
    title: "Bar"
    subtitle: "Layout, position and modules for every monitor."

    readonly property var modules: {
        const all = [
            { "id": "launcher", "label": "Launcher" },
            { "id": "workspaces", "label": "Workspaces" },
            { "id": "active-window", "label": "Active window" },
            { "id": "media", "label": "Media" },
            { "id": "system", "label": "System" },
            { "id": "tray", "label": "Tray" },
            { "id": "notifications", "label": "Notifications" },
            { "id": "updates", "label": "Updates" },
            { "id": "network", "label": "Network" },
            { "id": "bluetooth", "label": "Bluetooth" },
            { "id": "audio", "label": "Audio" },
            { "id": "battery", "label": "Battery" },
            { "id": "clock", "label": "Clock" },
            { "id": "control-center", "label": "Control center" },
            { "id": "dashboard", "label": "Dashboard" },
            { "id": "settings", "label": "Settings" },
            { "id": "power", "label": "Power" },
            { "id": "spacer", "label": "Spacer" }
        ];
        const order = Settings.barModules || [];
        return all.slice().sort((a, b) => {
            const ai = order.indexOf(a.id);
            const bi = order.indexOf(b.id);
            if (ai === -1 && bi === -1)
                return 0;
            if (ai === -1)
                return 1;
            if (bi === -1)
                return -1;
            return ai - bi;
        });
    }

    ChoiceRow {
        width: parent.width
        label: "Layout"
        options: [
            { "value": "classic", "label": "Classic" },
            { "value": "segmented", "label": "Segmented" },
            { "value": "islands", "label": "Islands" },
            { "value": "pill", "label": "Pill" },
            { "value": "notch", "label": "Notch" },
            { "value": "minimal", "label": "Minimal" }
        ]
        value: Settings.barLayout
        onSelected: (value) => Settings.set("barLayout", value)
    }

    ChoiceRow {
        width: parent.width
        label: "Position"
        options: [
            { "value": "top", "label": "Top" },
            { "value": "bottom", "label": "Bottom" }
        ]
        value: Settings.barPosition
        onSelected: (value) => Settings.set("barPosition", value)
    }

    SliderRow {
        width: parent.width
        label: "Bar height"
        value: Settings.barHeight
        from: 28
        to: 56
        suffix: "px"
        onMoved: (value) => Settings.set("barHeight", Math.round(value))
    }

    SliderRow {
        width: parent.width
        label: "Module gap"
        value: Settings.barGap
        from: 0
        to: 18
        suffix: "px"
        onMoved: (value) => Settings.set("barGap", Math.round(value))
    }

    SliderRow {
        width: parent.width
        label: "Screen margin"
        value: Settings.barMargin
        from: 0
        to: 24
        suffix: "px"
        onMoved: (value) => Settings.set("barMargin", Math.round(value))
    }

    ToggleRow {
        width: parent.width
        label: "Auto hide"
        description: "Reveal the bar when the pointer reaches the edge"
        checked: Settings.barAutoHide
        onToggled: (value) => Settings.set("barAutoHide", value)
    }

    ToggleRow {
        width: parent.width
        label: "Show on all monitors"
        description: "Create one bar per connected display"
        checked: Settings.barShowOnAllMonitors
        onToggled: (value) => Settings.set("barShowOnAllMonitors", value)
    }

    Text {
        text: "Modules"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: root.modules

        Row {
            width: parent.width
            spacing: Theme.dp(4)

            ToggleRow {
                width: parent.width - Theme.dp(56)
                label: modelData.label
                checked: (Settings.barModules || []).indexOf(modelData.id) !== -1
                onToggled: Settings.toggleBarModule(modelData.id)
            }

            Rectangle {
                width: Theme.dp(24)
                height: Theme.dp(24)
                radius: Theme.radiusSmall
                color: upHover.containsMouse ? Theme.hover : "transparent"
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    text: "↑"
                    color: Theme.muted
                    font.pixelSize: Theme.fs(11)
                }

                MouseArea {
                    id: upHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.moveBarModule(modelData.id, -1)
                }
            }

            Rectangle {
                width: Theme.dp(24)
                height: Theme.dp(24)
                radius: Theme.radiusSmall
                color: downHover.containsMouse ? Theme.hover : "transparent"
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    text: "↓"
                    color: Theme.muted
                    font.pixelSize: Theme.fs(11)
                }

                MouseArea {
                    id: downHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.moveBarModule(modelData.id, 1)
                }
            }
        }
    }
}
