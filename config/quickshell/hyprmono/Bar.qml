import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

Scope {
    id: root
    property string styleName: "capsule"
    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "HH:mm")
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }
            margins.top: 8
            implicitHeight: 58
            color: "transparent"

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 40, 1120)
                height: 44
                radius: root.styleName === "terminal" ? 8 : 16
                color: "#e6090909"
                border.width: 1
                border.color: "#383838"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 14

                    Text {
                        text: "H Y P R M O N O"
                        color: "#f4f4f4"
                        font.family: "monospace"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    Rectangle {
                        width: 1
                        height: 20
                        color: "#454545"
                    }

                    RowLayout {
                        spacing: 4

                        Repeater {
                            model: Hyprland.workspaces

                            delegate: Rectangle {
                                required property var modelData
                                implicitWidth: 30
                                implicitHeight: 28
                                radius: 7
                                color: modelData.focused ? "#eeeeee" : "#202020"

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.name && modelData.name.length
                                        ? modelData.name
                                        : String(modelData.id)
                                    color: modelData.focused ? "#090909" : "#bdbdbd"
                                    font.pixelSize: 11
                                    font.family: "monospace"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: modelData.activate()
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.maximumWidth: 240
                        text: Hyprland.activeToplevel
                            ? Hyprland.activeToplevel.title
                            : "Desktop"
                        color: "#929292"
                        elide: Text.ElideRight
                        font.pixelSize: 11
                    }

                    Repeater {
                        model: Mpris.players

                        delegate: Text {
                            required property var modelData
                            visible: index === 0
                            Layout.maximumWidth: 210
                            text: modelData.trackTitle.length
                                ? modelData.trackArtist + "  /  " + modelData.trackTitle
                                : modelData.identity
                            color: "#c9c9c9"
                            elide: Text.ElideRight
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: root.clockText
                        color: "#f4f4f4"
                        font.family: "monospace"
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        text: "⌘"
                        color: "#bdbdbd"
                        font.pixelSize: 16

                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached({
                                command: ["qs", "ipc", "call", "hyprmono", "toggleSettings"]
                            })
                        }
                    }
                }
            }
        }
    }
}
