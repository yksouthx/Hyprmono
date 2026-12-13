import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs

Rectangle {
    id: card

    property var notification: null
    property bool compact: false
    property int groupCount: 1
    signal dismissed()

    width: parent ? parent.width : implicitWidth
    implicitHeight: content.implicitHeight + (compact ? Theme.dp(20) : Theme.dp(24))
    radius: Theme.radius
    color: Theme.surfaceAlt
    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.surfaceHigh }
        GradientStop { position: 1.0; color: Theme.surfaceAlt }
    }
    border.width: 1
    border.color: notification && notification.urgency === NotificationUrgency.Critical ? Theme.withAlpha(Theme.danger, 0.6) : Theme.border

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 1
        width: 2
        radius: 1
        color: notification && notification.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.accent
        opacity: notification && notification.urgency === NotificationUrgency.Critical ? 0.9 : 0.55
    }

    Column {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: compact ? Theme.dp(10) : Theme.dp(12)
        spacing: Theme.dp(7)

        Row {
            width: parent.width
            spacing: Theme.dp(9)

            Rectangle {
                width: Theme.dp(28)
                height: Theme.dp(28)
                radius: Theme.radiusSmall
                color: Theme.accentSoft
                border.width: 1
                border.color: Theme.accentBorder

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.dp(17)
                    source: Quickshell.iconPath(Notifications.appIcon(card.notification), "dialog-information")
                }
            }

            Column {
                width: parent.width - Theme.dp(68)
                spacing: 0

                Text {
                    width: parent.width
                    text: card.notification ? Notifications.appName(card.notification).toUpperCase() + (card.groupCount > 1 ? "  ×" + card.groupCount : "") : ""
                    color: Theme.accent
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                    font.letterSpacing: 0.6
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: card.notification ? (card.notification.summary || "Notification") : ""
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            Item {
                width: Theme.dp(20)
                height: Theme.dp(20)

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    color: closeHover.containsMouse ? Theme.fg : Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(16)
                }

                MouseArea {
                    id: closeHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.notification)
                            Notifications.dismiss(card.notification);
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: card.notification && card.notification.body && card.notification.body.length > 0
            text: card.notification ? card.notification.body : ""
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(10)
            wrapMode: Text.WordWrap
            maximumLineCount: card.compact ? 3 : 8
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        Row {
            width: parent.width
            spacing: Theme.dp(6)
            visible: card.notification && card.notification.actions && card.notification.actions.length > 0

            Repeater {
                model: card.notification ? card.notification.actions : []

                Rectangle {
                    width: actionText.implicitWidth + Theme.dp(18)
                    height: Theme.dp(26)
                    radius: Theme.radiusSmall
                    color: actionHover.containsMouse ? Theme.accentSoft : Theme.surfaceHigh
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        text: modelData.label || modelData.text || modelData.identifier || "Action"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    MouseArea {
                        id: actionHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            modelData.invoke();
                            Notifications.dismiss(card.notification);
                        }
                    }
                }
            }
        }
    }
}
