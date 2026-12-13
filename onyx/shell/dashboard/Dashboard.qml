import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import qs

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: Onyx.panel === "dashboard" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-dashboard"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim

        MouseArea {
            anchors.fill: parent
            onClicked: Onyx.closePanels()
        }
    }

    PanelSurface {
        anchors.fill: parent
        anchors.topMargin: Theme.dp(28) + (Settings.barPosition === "bottom" ? 0 : Theme.barHeight)
        anchors.bottomMargin: Theme.dp(28) + (Settings.barPosition === "bottom" ? Theme.barHeight : 0)
        anchors.leftMargin: Theme.dp(28)
        anchors.rightMargin: Theme.dp(28)
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(18)
            spacing: Theme.dp(14)

            Row {
                id: headerRow

                width: parent.width
                spacing: Theme.dp(12)

                Column {
                    width: parent.width - Theme.dp(224)
                    spacing: 2

                    Text {
                        text: "ONYX / HOME"
                        color: Theme.accent
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                        font.letterSpacing: 1.4
                    }

                    Text {
                        text: "Dashboard"
                        color: Theme.fg
                        font.family: Theme.displayFont
                        font.pixelSize: Theme.fs(25)
                        font.weight: Font.Light
                        font.letterSpacing: 0.4
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, d MMMM · HH:mm")
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(10)
                    }
                }

                ActionButton {
                    width: Theme.dp(116)
                    height: Theme.dp(32)
                    label: "Edit widgets"
                    icon: "document-edit-symbolic"
                    fallback: "document-edit"
                    onClicked: {
                        Onyx.closePanels();
                        Onyx.editWidgets = true;
                    }
                }

                IconButton {
                    icon: "preferences-system-symbolic"
                    fallback: "preferences-system"
                    onClicked: Onyx.openSettings("widgets")
                }

                IconButton {
                    glyph: "×"
                    danger: true
                    onClicked: Onyx.closePanels()
                }
            }

            SectionHeader {
                id: sectionHeader

                width: parent.width
                label: "Widgets"
                detail: (Settings.dashboardWidgets || []).length + " active"
            }

            Flickable {
                width: parent.width
                height: parent.height - headerRow.height - sectionHeader.height - footerRow.height - Theme.dp(42)
                clip: true
                contentWidth: width
                contentHeight: grid.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Grid {
                    id: grid
                    width: parent.width
                    columns: width > Theme.dp(1000) ? 3 : 2
                    spacing: Theme.dp(12)

                    Repeater {
                        model: Settings.dashboardWidgets || []

                        PanelSurface {
                            width: (grid.width - (grid.columns - 1) * grid.spacing) / grid.columns
                            height: Theme.dp(240)
                            radius: Theme.radius
                            fill: Theme.surface
                            topFill: Theme.surfaceHigh
                            bottomFill: Theme.surface
                            padding: Theme.panelInset

                            Loader {
                                id: loader
                                anchors.fill: parent
                                source: "../widgets/" + Widgets.componentPath(modelData)
                            }
                        }
                    }
                }
            }

            Row {
                id: footerRow

                width: parent.width
                spacing: Theme.dp(8)

                ActionButton {
                    width: (parent.width - Theme.dp(16)) / 3
                    label: "Control center"
                    icon: "applications-utilities-symbolic"
                    fallback: "applications-utilities"
                    onClicked: Onyx.openPanel("control")
                }

                ActionButton {
                    width: (parent.width - Theme.dp(16)) / 3
                    label: "Next wallpaper"
                    icon: "image-x-generic-symbolic"
                    fallback: "image-x-generic"
                    onClicked: Wallpaper.next()
                }

                ActionButton {
                    width: (parent.width - Theme.dp(16)) / 3
                    label: "Lock screen"
                    icon: "system-lock-screen-symbolic"
                    fallback: "system-lock-screen"
                    onClicked: Onyx.lock()
                }
            }
        }
    }
}
