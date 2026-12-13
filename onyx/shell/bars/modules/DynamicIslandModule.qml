import QtQuick
import ".."
import qs

Item {
    id: root

    property var hostWindow: null
    property string moduleKey: "dynamic-island"

    implicitWidth: island.implicitWidth

    DynamicIsland {
        id: island
        anchors.fill: parent
        hostWindow: root.hostWindow
    }
}
