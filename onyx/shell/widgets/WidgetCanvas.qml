import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PanelWindow {
    id: canvas

    property bool paletteOpen: false
    readonly property var visibleWidgets: (Widgets.activeLayout || []).filter((widget) => {
        return Widgets.shouldRender(widget);
    })

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: (Settings.widgetsEnabled === true || Onyx.editWidgets) && (!Onyx.gamingActive || Onyx.editWidgets) && (!(Settings.widgetHideFullscreen && Onyx.fullscreenActive) || Onyx.editWidgets)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: Onyx.editWidgets || Settings.widgetOnTop ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: Onyx.editWidgets ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-widgets"
    // Desktop widgets are decorative unless edit mode is active. A zero-sized
    // mask keeps the full-screen canvas click-through in normal use; without it
    // a layer-shell surface would swallow clicks meant for application windows.
    mask: Region { item: Onyx.editWidgets ? editOverlay : emptyMask }

    Item {
        id: emptyMask
        width: 0
        height: 0
    }

    Rectangle {
        id: editOverlay
        anchors.fill: parent
        visible: Onyx.editWidgets
        color: Qt.rgba(0, 0, 0, 0.16)

        MouseArea {
            anchors.fill: parent
            onClicked: {
                canvas.paletteOpen = false;
            }
        }
    }

    Repeater {
        model: canvas.visibleWidgets

        WidgetFrame {
            widget: modelData
            canvas: canvas
        }
    }

    Rectangle {
        id: toolbar

        visible: Onyx.editWidgets
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.dp(24)
        width: toolbarRow.implicitWidth + Theme.dp(24)
        height: Theme.dp(46)
        radius: Theme.radiusLarge
        color: Theme.panel
        border.width: 1
        border.color: Theme.border

        Row {
            id: toolbarRow
            anchors.centerIn: parent
            spacing: Theme.dp(8)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Editing " + Widgets.activeLayoutName
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
            }

            Rectangle {
                width: Theme.dp(104)
                height: Theme.dp(30)
                radius: Theme.radiusSmall
                color: addHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: canvas.paletteOpen ? "Close palette" : "Add widget"
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                }

                MouseArea {
                    id: addHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: canvas.paletteOpen = !canvas.paletteOpen
                }
            }

            Rectangle {
                width: Theme.dp(70)
                height: Theme.dp(30)
                radius: Theme.radiusSmall
                color: doneHover.containsMouse ? Theme.accentSoft : Theme.accent
                border.width: 1
                border.color: Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "Done"
                    color: Theme.onAccent
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: doneHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Onyx.editWidgets = false;
                        canvas.paletteOpen = false;
                    }
                }
            }
        }
    }

    Rectangle {
        id: palette

        visible: Onyx.editWidgets && canvas.paletteOpen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: toolbar.top
        anchors.bottomMargin: Theme.dp(10)
        width: Math.min(Theme.dp(720), parent.width - Theme.dp(40))
        height: Math.min(Theme.dp(360), paletteFlow.implicitHeight + Theme.dp(32))
        radius: Theme.radiusLarge
        color: Theme.panel
        border.width: 1
        border.color: Theme.border
        clip: true

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(16)
            spacing: Theme.dp(10)

            Text {
                text: "Widgets"
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(13)
                font.weight: Font.DemiBold
            }

            Flow {
                id: paletteFlow
                width: parent.width
                spacing: Theme.dp(8)

                Repeater {
                    model: Widgets.registry

                    Rectangle {
                        width: (paletteFlow.width - Theme.dp(16)) / 3
                        height: Theme.dp(56)
                        radius: Theme.radiusSmall
                        color: paletteHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                        border.width: 1
                        border.color: Theme.border

                        Column {
                            anchors.centerIn: parent
                            spacing: 1
                            width: parent.width - Theme.dp(12)

                            Text {
                                width: parent.width
                                text: modelData.name
                                color: Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(10)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: modelData.description
                                color: Theme.muted
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(8)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: paletteHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Widgets.add(modelData.type, Theme.dp(48) + Math.random() * Theme.dp(120), Theme.dp(48) + Math.random() * Theme.dp(80));
                                canvas.paletteOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
