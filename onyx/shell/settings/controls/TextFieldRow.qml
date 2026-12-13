import QtQuick
import qs

Item {
    id: root

    property string label: ""
    property string value: ""
    property string placeholder: ""
    property bool secret: false
    property alias text: input.text
    signal edited(string value)

    implicitHeight: Theme.dp(46)

    onValueChanged: input.text = root.value
    Component.onCompleted: input.text = root.value

    Text {
        id: labelItem
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(150)
        text: root.label
        color: Theme.fg
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(11)
        elide: Text.ElideRight
    }

    Rectangle {
        anchors.left: labelItem.right
        anchors.leftMargin: Theme.dp(8)
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.dp(30)
        radius: Theme.radiusSmall
        color: Theme.surfaceAlt
        border.width: 1
        border.color: input.activeFocus ? Theme.accentBorder : Theme.border

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(9)
            anchors.rightMargin: Theme.dp(9)
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(11)
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            clip: true
            onEditingFinished: root.edited(text)
            onAccepted: root.edited(text)
        }

        Text {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(9)
            verticalAlignment: Text.AlignVCenter
            visible: input.text.length === 0
            text: root.placeholder
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(10)
            elide: Text.ElideRight
        }
    }
}
