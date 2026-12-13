import QtQuick
import qs

Item {
    property var hostWindow: null
    property string moduleKey: "spacer"
    anchors.fill: parent
    implicitWidth: Theme.dp(8)
    implicitHeight: Theme.barHeight
}
