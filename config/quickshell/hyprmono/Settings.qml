import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

FloatingWindow {
    id: root
    property bool visible: false
    property string barStyle: "capsule"
    property bool widgetsEnabled: true
    signal barStyleSelected(string style)
    signal widgetsEnabledSelected(bool enabled)
    signal dismissed()

    title: "HyprMono Settings"
    width: 760
    height: 560
    color: "#090909"

    Rectangle {
        anchors.fill: parent
        color: "#090909"
        border.width: 1
        border.color: "#383838"
        radius: 18

        RowLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 24

            ColumnLayout {
                Layout.preferredWidth: 190
                Layout.fillHeight: true
                spacing: 14

                Text {
                    text: "H Y P R M O N O"
                    color: "#f4f4f4"
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.bold: true
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#383838" }

                Text {
                    text: "APPEARANCE"
                    color: "#eeeeee"
                    font.pixelSize: 12
                }

                Text {
                    text: "DESKTOP"
                    color: "#777777"
                    font.pixelSize: 12
                }

                Text {
                    text: "KEYBINDINGS"
                    color: "#777777"
                    font.pixelSize: 12
                }

                Text {
                    text: "ABOUT"
                    color: "#777777"
                    font.pixelSize: 12
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: "QUICKSHELL 0.3.2+"
                    color: "#666666"
                    font.family: "monospace"
                    font.pixelSize: 9
                }
            }

            Rectangle {
                width: 1
                Layout.fillHeight: true
                color: "#383838"
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 18

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Desktop settings"
                        color: "#f4f4f4"
                        font.pixelSize: 22
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "×"
                        color: "#aaaaaa"
                        font.pixelSize: 24
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.dismissed()
                        }
                    }
                }

                Text {
                    text: "BAR STYLE"
                    color: "#888888"
                    font.family: "monospace"
                    font.pixelSize: 10
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: [
                            { label: "Floating capsule", value: "capsule" },
                            { label: "Terminal", value: "terminal" }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 72
                            radius: 10
                            color: root.barStyle === modelData.value ? "#252525" : "#141414"
                            border.width: 1
                            border.color: root.barStyle === modelData.value ? "#bdbdbd" : "#383838"

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: modelData.label
                                    color: "#eeeeee"
                                    font.pixelSize: 12
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                Text {
                                    text: modelData.value === "terminal" ? "[ 01 | 02 | 03 ]" : "◦  01   02   03  ◦"
                                    color: "#888888"
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.barStyleSelected(modelData.value)
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#303030" }

                Text {
                    text: "DESKTOP WIDGETS"
                    color: "#888888"
                    font.family: "monospace"
                    font.pixelSize: 10
                }

                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: "Show widgets on empty workspaces"
                            color: "#eeeeee"
                            font.pixelSize: 13
                        }

                        Text {
                            text: "Clock, calendar and media information"
                            color: "#777777"
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        width: 58
                        height: 30
                        radius: 15
                        color: root.widgetsEnabled ? "#eeeeee" : "#292929"
                        border.width: 1
                        border.color: "#555555"

                        Rectangle {
                            width: 22
                            height: 22
                            radius: 11
                            y: 3
                            x: root.widgetsEnabled ? 33 : 3
                            color: root.widgetsEnabled ? "#090909" : "#aaaaaa"
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.widgetsEnabledSelected(!root.widgetsEnabled)
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#303030" }

                Text {
                    text: "KEYBINDINGS"
                    color: "#888888"
                    font.family: "monospace"
                    font.pixelSize: 10
                }

                GridLayout {
                    columns: 2
                    rowSpacing: 10
                    columnSpacing: 24

                    Text { text: "Launcher"; color: "#bbbbbb"; font.pixelSize: 12 }
                    Text { text: "SUPER  +  R"; color: "#eeeeee"; font.family: "monospace"; font.pixelSize: 11 }
                    Text { text: "Settings"; color: "#bbbbbb"; font.pixelSize: 12 }
                    Text { text: "SUPER  +  I"; color: "#eeeeee"; font.family: "monospace"; font.pixelSize: 11 }
                    Text { text: "Toggle widgets"; color: "#bbbbbb"; font.pixelSize: 12 }
                    Text { text: "SUPER  +  SHIFT  +  W"; color: "#eeeeee"; font.family: "monospace"; font.pixelSize: 11 }
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: "Changes apply immediately to this shell session."
                    color: "#666666"
                    font.pixelSize: 10
                }
            }
        }
    }
}
