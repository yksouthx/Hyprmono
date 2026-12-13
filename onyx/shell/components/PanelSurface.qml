import QtQuick
import qs

Item {
    id: root

    default property alias contentData: content.data

    property real radius: Theme.radiusLarge
    property color fill: Theme.panel
    property color topFill: Theme.withAlpha(Theme.surfaceHigh, Theme.panelOpacity)
    property color bottomFill: Theme.panel
    property color borderColor: Theme.border
    property color rimColor: Theme.withAlpha(Theme.fg, Theme.isLight ? 0.14 : 0.07)
    property color accentColor: Theme.accent
    property bool accentEdge: false
    property int accentWidth: Theme.dp(2)
    property bool hovered: false
    property int padding: 0
    property bool clipContent: true

    implicitWidth: content.implicitWidth + root.padding * 2
    implicitHeight: content.implicitHeight + root.padding * 2
    clip: root.clipContent

    Rectangle {
        id: shell

        anchors.fill: parent
        radius: root.radius
        color: root.fill
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.topFill }
            GradientStop { position: 0.55; color: root.fill }
            GradientStop { position: 1.0; color: root.bottomFill }
        }
        border.width: 1
        border.color: root.hovered ? Theme.borderStrong : root.borderColor

        Behavior on border.color {
            ColorAnimation { duration: Theme.durationFast }
        }
    }

    Rectangle {
        visible: root.radius > 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: 1
        radius: 1
        color: root.rimColor
    }

    Rectangle {
        visible: root.accentEdge
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: root.accentWidth
        radius: Math.min(root.radius, root.accentWidth / 2)
        color: root.accentColor
        opacity: 0.88
    }

    Item {
        id: content

        anchors.fill: parent
        anchors.margins: root.padding
    }
}
