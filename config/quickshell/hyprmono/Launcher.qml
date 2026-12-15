import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

FloatingWindow {
    id: root
    property bool visible: false
    signal dismissed()

    title: "HyprMono Launcher"
    width: 620
    height: 650
    color: "#090909"

    Rectangle {
        anchors.fill: parent
        color: "#090909"
        border.width: 1
        border.color: "#383838"
        radius: 18

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "LAUNCHER"
                    color: "#f4f4f4"
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "ESC"
                    color: "#777777"
                    font.family: "monospace"
                    font.pixelSize: 10
                }
            }

            TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search applications..."
                color: "#f4f4f4"
                placeholderTextColor: "#777777"
                font.pixelSize: 16
                selectByMouse: true
                background: Rectangle {
                    color: "#151515"
                    radius: 10
                    border.width: 1
                    border.color: "#454545"
                }

                Keys.onEscapePressed: root.dismissed()
            }

            Text {
                text: "APPLICATIONS"
                color: "#777777"
                font.family: "monospace"
                font.pixelSize: 10
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: DesktopEntries.applications
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    required property var modelData
                    width: appList.width
                    height: visible ? 48 : 0
                    visible: search.text.length === 0
                        || modelData.name.toLowerCase().indexOf(search.text.toLowerCase()) !== -1
                        || modelData.genericName.toLowerCase().indexOf(search.text.toLowerCase()) !== -1

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: mouse.containsMouse ? "#252525" : "transparent"
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Image {
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                            sourceSize.width: 24
                            sourceSize.height: 24
                            width: 24
                            height: 24
                            fillMode: Image.PreserveAspectFit
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: modelData.name
                                color: "#eeeeee"
                                font.pixelSize: 13
                            }

                            Text {
                                text: modelData.genericName || modelData.comment
                                color: "#777777"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            text: "↵"
                            color: "#777777"
                            font.pixelSize: 13
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            modelData.execute();
                            root.dismissed();
                        }
                    }
                }
            }

            Text {
                text: "SUPER  +  R     /     ESC TO CLOSE"
                color: "#666666"
                font.family: "monospace"
                font.pixelSize: 10
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            search.text = "";
            search.forceActiveFocus();
        }
    }
}
