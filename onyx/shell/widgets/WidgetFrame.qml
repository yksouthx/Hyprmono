import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

Rectangle {
    id: frame

    property var widget: null
    property var canvas: null
    readonly property var definition: Widgets.definition(widget ? widget.type : "clock")
    property real dragOffsetX: 0
    property real dragOffsetY: 0
    property real resizeOffsetW: 0
    property real resizeOffsetH: 0
    property real dragStartX: 0
    property real dragStartY: 0

    x: (widget ? widget.x : 0) + dragOffsetX
    y: (widget ? widget.y : 0) + dragOffsetY
    width: (widget ? widget.w : 220) + resizeOffsetW
    height: (widget ? widget.h : 140) + resizeOffsetH
    radius: Theme.radius
    color: Theme.surface
    border.width: 1
    border.color: Onyx.editWidgets ? Theme.accentBorder : Theme.border

    Rectangle {
        id: header

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Onyx.editWidgets ? Theme.dp(28) : 0
        visible: Onyx.editWidgets
        color: "transparent"

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Theme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            text: frame.definition.name
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
        }

        Text {
            anchors.right: removeHover.left
            anchors.rightMargin: Theme.dp(4)
            anchors.verticalCenter: parent.verticalCenter
            text: "⠿"
            color: Theme.muted
            font.family: Theme.monoFont
            font.pixelSize: Theme.fs(12)
        }

        Rectangle {
            id: removeHover

            anchors.right: parent.right
            anchors.rightMargin: Theme.dp(6)
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.dp(18)
            height: Theme.dp(18)
            radius: Theme.radiusSmall
            color: removeArea.containsMouse ? Theme.withAlpha(Theme.danger, 0.2) : "transparent"

            Text {
                anchors.centerIn: parent
                text: "×"
                color: Theme.danger
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(13)
            }

            MouseArea {
                id: removeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Widgets.remove(frame.widget.id)
            }
        }

        DragHandler {
            id: drag

            enabled: Onyx.editWidgets
            onActiveChanged: {
                if (drag.active) {
                    frame.dragStartX = frame.widget ? frame.widget.x : 0;
                    frame.dragStartY = frame.widget ? frame.widget.y : 0;
                } else {
                    if (frame.widget)
                        Widgets.move(frame.widget.id, frame.widget.x + frame.dragOffsetX, frame.widget.y + frame.dragOffsetY);
                    frame.dragOffsetX = 0;
                    frame.dragOffsetY = 0;
                }
            }
            onTranslationChanged: {
                if (!drag.active)
                    return ;

                frame.dragOffsetX = drag.activeTranslation.x;
                frame.dragOffsetY = drag.activeTranslation.y;
            }
        }
    }

    Loader {
        id: loader

        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.dp(8)
        source: Widgets.componentPath(frame.widget ? frame.widget.type : "clock")
    }

    Rectangle {
        visible: Onyx.editWidgets
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: Theme.dp(18)
        height: Theme.dp(18)
        color: "transparent"

        Text {
            anchors.centerIn: parent
            text: "◢"
            color: Theme.muted
            font.pixelSize: Theme.fs(10)
        }

        MouseArea {
            id: resizeArea
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            property real startW: 0
            property real startH: 0
            property real startX: 0
            property real startY: 0
            onPressed: (mouse) => {
                startW = frame.width;
                startH = frame.height;
                startX = mouse.x;
                startY = mouse.y;
            }
            onPositionChanged: (mouse) => {
                if (!pressed)
                    return ;

                frame.resizeOffsetW = Math.max(180, startW + mouse.x - startX) - (frame.widget ? frame.widget.w : 0);
                frame.resizeOffsetH = Math.max(110, startH + mouse.y - startY) - (frame.widget ? frame.widget.h : 0);
            }
            onReleased: {
                if (frame.widget)
                    Widgets.resize(frame.widget.id, frame.width, frame.height);
                frame.resizeOffsetW = 0;
                frame.resizeOffsetH = 0;
            }
        }
    }
}
