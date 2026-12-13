import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property var options: []
    property string value: ""
    signal selected(string value)

    implicitHeight: content.implicitHeight

    Column {
        id: content

        width: parent.width
        spacing: Theme.dp(6)

        Text {
            text: root.label
            color: Theme.fg
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(12)
        }

        Flow {
            width: parent.width
            spacing: Theme.dp(6)

            Repeater {
                model: root.options

                Rectangle {
                    readonly property string optionValue: typeof modelData === "string" ? modelData : modelData.value
                    readonly property string optionLabel: typeof modelData === "string" ? modelData : modelData.label

                    width: optionText.implicitWidth + Theme.dp(18)
                    height: Theme.dp(28)
                    radius: Theme.radiusSmall
                    color: root.value === optionValue ? Theme.accentSoft : (hover.containsMouse ? Theme.hover : "transparent")
                    border.width: 1
                    border.color: root.value === optionValue ? Theme.accentBorder : Theme.border

                    Behavior on color {
                        ColorAnimation { duration: Theme.durationFast }
                    }

                    Rectangle {
                        visible: root.value === optionValue
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 1
                        height: 1
                        radius: 1
                        color: Theme.accent
                        opacity: 0.7
                    }

                    Text {
                        id: optionText
                        anchors.centerIn: parent
                        text: optionLabel
                        color: root.value === optionValue ? Theme.accent : Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(10)
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selected(optionValue)
                    }
                }
            }
        }
    }
}
