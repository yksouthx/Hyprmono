import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PanelWindow {
    id: bar

    readonly property bool bottom: Settings.barPosition === "bottom"
    property bool revealed: false
    readonly property bool autoHide: Settings.barAutoHide === true
    readonly property var layouts: ({
        "classic": classicComponent,
        "segmented": segmentedComponent,
        "islands": islandsComponent,
        "pill": pillComponent,
        "notch": notchComponent,
        "minimal": minimalComponent
    })

    anchors {
        top: !bar.bottom
        bottom: bar.bottom
        left: true
        right: true
    }
    margins {
        top: bar.bottom ? 0 : Theme.dp(Settings.barMargin)
        bottom: bar.bottom ? Theme.dp(Settings.barMargin) : 0
        left: Theme.dp(Settings.barMargin)
        right: Theme.dp(Settings.barMargin)
    }
    implicitHeight: bar.autoHide && !bar.revealed ? Theme.dp(3) : Theme.barHeight
    exclusiveZone: bar.autoHide ? 0 : Theme.barHeight + Theme.dp(Settings.barMargin)
    color: "transparent"
    visible: true
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "onyx-bar"

    HoverHandler {
        onHoveredChanged: bar.revealed = hovered
    }

    Loader {
        anchors.fill: parent
        sourceComponent: bar.layouts[Settings.barLayout] || bar.layouts.islands
    }

    Component {
        id: classicComponent

        BarClassic {
            hostWindow: bar
        }
    }

    Component {
        id: segmentedComponent

        BarSegmented {
            hostWindow: bar
        }
    }

    Component {
        id: islandsComponent

        BarIslands {
            hostWindow: bar
        }
    }

    Component {
        id: pillComponent

        BarPill {
            hostWindow: bar
        }
    }

    Component {
        id: notchComponent

        BarNotch {
            hostWindow: bar
        }
    }

    Component {
        id: minimalComponent

        BarMinimal {
            hostWindow: bar
        }
    }
}
