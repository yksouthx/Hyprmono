import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

Scope {
    id: root
    property bool enabled: true
    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "dddd, d MMMM")

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            root.clockText = Qt.formatDateTime(new Date(), "HH:mm");
            root.dateText = Qt.formatDateTime(new Date(), "dddd, d MMMM");
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.enabled
                && Hyprland.focusedMonitor
                && Hyprland.monitorFor(modelData).name === Hyprland.focusedMonitor.name
            anchors {
                left: true
                bottom: true
            }
            margins {
                left: 28
                bottom: 34
            }
            implicitWidth: 390
            implicitHeight: 230
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: 18
                color: "#d8090909"
                border.width: 1
                border.color: "#383838"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 8

                    Text {
                        text: root.clockText
                        color: "#f4f4f4"
                        font.family: "monospace"
                        font.pixelSize: 42
                        font.bold: true
                    }

                    Text {
                        text: root.dateText
                        color: "#aaaaaa"
                        font.pixelSize: 12
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: "#383838"
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "NOW PLAYING"
                            color: "#777777"
                            font.family: "monospace"
                            font.pixelSize: 9
                        }

                        Item { Layout.fillWidth: true }

                        Repeater {
                            model: Mpris.players

                            delegate: Text {
                                required property var modelData
                                visible: index === 0
                                text: modelData.isPlaying ? "PLAYING" : "PAUSED"
                                color: "#aaaaaa"
                                font.family: "monospace"
                                font.pixelSize: 9
                            }
                        }
                    }

                    Repeater {
                        model: Mpris.players

                        delegate: Text {
                            required property var modelData
                            visible: index === 0
                            Layout.fillWidth: true
                            text: modelData.trackTitle.length
                                ? modelData.trackArtist + " — " + modelData.trackTitle
                                : "No media playing"
                            color: "#eeeeee"
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
