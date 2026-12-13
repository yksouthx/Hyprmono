import QtQuick
import "../controls"
import qs

PageShell {
    title: "Wallpaper"
    subtitle: "Gallery, rotation and per-monitor backgrounds."

    Row {
        width: parent.width
        spacing: Theme.dp(12)

        Rectangle {
            width: Theme.dp(220)
            height: Theme.dp(124)
            radius: Theme.radius
            color: Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border
            clip: true

            Image {
                anchors.fill: parent
                source: Settings.wallpaperPath || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 440
                sourceSize.height: 248
            }

            Text {
                anchors.centerIn: parent
                visible: !Settings.wallpaperPath
                text: "No wallpaper"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
            }
        }

        Column {
            width: parent.width - Theme.dp(232)
            spacing: Theme.dp(6)

            Text {
                width: parent.width
                text: Wallpaper.current ? Wallpaper.name(Wallpaper.current) : "No wallpaper selected"
                color: Theme.fg
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(12)
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: Wallpaper.gallery.length + " images in the gallery"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
            }

            Row {
                spacing: Theme.dp(6)

                Rectangle {
                    width: Theme.dp(76)
                    height: Theme.dp(28)
                    radius: Theme.radiusSmall
                    color: nextHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Next"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    MouseArea {
                        id: nextHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Wallpaper.next()
                    }
                }

                Rectangle {
                    width: Theme.dp(76)
                    height: Theme.dp(28)
                    radius: Theme.radiusSmall
                    color: randomHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Random"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    MouseArea {
                        id: randomHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Wallpaper.random()
                    }
                }

                Rectangle {
                    width: Theme.dp(76)
                    height: Theme.dp(28)
                    radius: Theme.radiusSmall
                    color: refreshHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Rescan"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    MouseArea {
                        id: refreshHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Wallpaper.refresh()
                    }
                }
            }
        }
    }

    SliderRow {
        width: parent.width
        label: "Rotation"
        value: Settings.wallpaperScheduleMinutes
        from: 0
        to: 240
        suffix: "m"
        onMoved: (value) => Wallpaper.setSchedule(Math.round(value))
    }

    Text {
        text: "Gallery"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Grid {
        width: parent.width
        columns: 3
        spacing: Theme.dp(8)

        Repeater {
            model: Wallpaper.gallery

            Rectangle {
                width: (parent.width - Theme.dp(16)) / 3
                height: Theme.dp(96)
                radius: Theme.radiusSmall
                color: Theme.surfaceAlt
                border.width: 1
                border.color: Settings.wallpaperPath === modelData ? Theme.accent : Theme.border
                clip: true

                Image {
                    anchors.fill: parent
                    source: modelData
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 240
                    sourceSize.height: 160
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Theme.dp(22)
                    color: Qt.rgba(0, 0, 0, 0.55)

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.dp(6)
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Theme.dp(12)
                        text: Wallpaper.name(modelData)
                        color: "#ffffff"
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(8)
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Wallpaper.set(modelData)
                }
            }
        }
    }

    Text {
        text: "Profiles"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: Object.keys(Wallpaper.profiles || {})

        Row {
            width: parent.width
            spacing: Theme.dp(6)

            Rectangle {
                width: parent.width - Theme.dp(132)
                height: Theme.dp(32)
                radius: Theme.radiusSmall
                color: Theme.surfaceAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.dp(9)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(10)
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Wallpaper.applyProfile(modelData)
                }
            }

            Rectangle {
                width: Theme.dp(62)
                height: Theme.dp(32)
                radius: Theme.radiusSmall
                color: deleteProfileHover.containsMouse ? Theme.withAlpha(Theme.danger, 0.16) : Theme.surfaceAlt
                border.width: 1
                border.color: Theme.withAlpha(Theme.danger, 0.4)

                Text {
                    anchors.centerIn: parent
                    text: "Delete"
                    color: Theme.danger
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                }

                MouseArea {
                    id: deleteProfileHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Wallpaper.removeProfile(modelData)
                }
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Save profile"
        placeholder: "Profile name"
        onEdited: (value) => {
            if (value.trim().length > 0)
                Wallpaper.saveProfile(value.trim());
        }
    }
}
