import QtQuick
import qs

Item {
    anchors.fill: parent

    Column {
        anchors.fill: parent
        spacing: Theme.dp(6)

        Row {
            width: parent.width

            Text {
                text: "Notes"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                font.weight: Font.DemiBold
            }

            Item { width: parent.width - Theme.dp(50); height: 1 }

            Text {
                text: Onyx.editWidgets ? "editing" : "read only"
                color: Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(8)
            }
        }

        Rectangle {
            width: parent.width
            height: parent.height - Theme.dp(20)
            radius: Theme.radiusSmall
            color: Theme.surfaceAlt
            border.width: 1
            border.color: notes.activeFocus ? Theme.accentBorder : Theme.border

            TextEdit {
                id: notes
                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                color: Theme.fg
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(10)
                wrapMode: TextEdit.Wrap
                readOnly: !Onyx.editWidgets
                text: Settings.notes || ""
                onTextChanged: saveTimer.restart()
                Keys.onEscapePressed: focus = false
            }

            Text {
                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                visible: notes.text.length === 0
                text: Onyx.editWidgets ? "Type a note…" : "No notes"
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(9)
                wrapMode: Text.WordWrap
            }
        }
    }

    Timer {
        id: saveTimer
        interval: 600
        onTriggered: Settings.set("notes", notes.text)
    }
}
