import QtQuick
import qs

Item {
    id: host

    property string moduleKey: ""
    property var hostWindow: null

    implicitWidth: {
        if (!loader.item || loader.item.visible === false)
            return 0;
        if (host.moduleKey === "dynamic-island")
            return loader.item.implicitWidth;
        return Onyx.moduleWidth(host.moduleKey);
    }
    implicitHeight: loader.item && loader.item.visible === false ? 0 : Theme.barHeight

    Loader {
        id: loader

        anchors.fill: parent
        source: Onyx.moduleSource(host.moduleKey)
        onLoaded: {
            if (loader.item) {
                loader.item.hostWindow = host.hostWindow;
                loader.item.moduleKey = host.moduleKey;
            }
        }
    }
}
