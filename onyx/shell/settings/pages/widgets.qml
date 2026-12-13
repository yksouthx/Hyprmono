import QtQuick
import "../controls"
import qs

PageShell {
    title: "Widgets"
    subtitle: "Desktop widget layouts and visibility."

    ToggleRow {
        width: parent.width
        label: "Desktop widgets"
        description: "Render the widget canvas on the desktop"
        checked: Settings.widgetsEnabled
        onToggled: (value) => Settings.set("widgetsEnabled", value)
    }

    ToggleRow {
        width: parent.width
        label: "Keep widgets above windows"
        description: "Use the top layer instead of the desktop layer"
        checked: Settings.widgetOnTop
        onToggled: (value) => Settings.set("widgetOnTop", value)
    }

    ToggleRow {
        width: parent.width
        label: "Hide in fullscreen"
        description: "Hide widgets while a fullscreen window is focused"
        checked: Settings.widgetHideFullscreen
        onToggled: (value) => Settings.set("widgetHideFullscreen", value)
    }

    ActionRow {
        width: parent.width
        label: "Edit widget layout"
        description: "Move, resize, add or remove desktop widgets"
        buttonText: "Edit"
        onClicked: {
            Onyx.closePanels();
            Onyx.editWidgets = true;
        }
    }

    Text {
        text: "Layouts"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: Widgets.layoutNames

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Rectangle {
                width: parent.width - Theme.dp(132)
                height: Theme.dp(34)
                radius: Theme.radiusSmall
                color: Widgets.activeLayoutName === modelData ? Theme.accentSoft : Theme.surfaceAlt
                border.width: 1
                border.color: Widgets.activeLayoutName === modelData ? Theme.accentBorder : Theme.border

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.dp(10)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: Widgets.activeLayoutName === modelData ? Theme.accent : Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Widgets.loadLayout(modelData)
                }
            }

            Rectangle {
                width: Theme.dp(58)
                height: Theme.dp(34)
                radius: Theme.radiusSmall
                color: saveHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "Save"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: saveHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Widgets.saveLayout(Widgets.activeLayoutName)
                }
            }

            Rectangle {
                width: Theme.dp(58)
                height: Theme.dp(34)
                radius: Theme.radiusSmall
                color: deleteHover.containsMouse ? Theme.withAlpha(Theme.danger, 0.16) : Theme.surfaceAlt
                border.width: 1
                border.color: modelData === "default" ? Theme.border : Theme.withAlpha(Theme.danger, 0.4)

                Text {
                    anchors.centerIn: parent
                    text: "Delete"
                    color: modelData === "default" ? Theme.muted : Theme.danger
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: deleteHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Widgets.deleteLayout(modelData)
                }
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "New layout"
        placeholder: "Layout name"
        onEdited: (value) => {
            if (value.trim().length > 0)
                Widgets.newLayout(value.trim());
        }
    }

    Text {
        text: "Widgets in " + Widgets.activeLayoutName
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: Widgets.activeLayout

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            ToggleRow {
                width: parent.width - Theme.dp(70)
                label: Widgets.definition(modelData.type).name
                description: modelData.type
                checked: modelData.enabled !== false
                onToggled: (value) => Widgets.toggle(modelData.id)
            }

            Rectangle {
                width: Theme.dp(62)
                height: Theme.dp(26)
                radius: Theme.radiusSmall
                color: removeWidgetHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    text: "Remove"
                    color: Theme.danger
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                }

                MouseArea {
                    id: removeWidgetHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Widgets.remove(modelData.id)
                }
            }
        }
    }
}
