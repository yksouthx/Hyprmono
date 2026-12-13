import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import "../settings/controls"
import "../components"
import qs

PanelWindow {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: root.sink ? root.sink.audio : null
    readonly property var wifiDevice: (Networking.devices.values || []).find((device) => {
        return device.type === DeviceType.Wifi;
    })
    readonly property var wifiNetworks: root.wifiDevice ? (root.wifiDevice.networks.values || []).slice().sort((a, b) => {
        if (a.connected !== b.connected)
            return a.connected ? -1 : 1;
        return (b.signalStrength || 0) - (a.signalStrength || 0);
    }) : []
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property var btDevices: root.btAdapter ? (root.btAdapter.devices.values || []) : []
    readonly property var player: (Mpris.players.values || []).length > 0 ? Mpris.players.values[0] : null
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: root.battery !== null && root.battery.isLaptopBattery === true

    property real brightnessValue: 50
    property var selectedNetwork: null
    property string password: ""
    property string pendingPower: ""
    property string error: ""

    readonly property bool barBottom: Settings.barPosition === "bottom"
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins {
        top: root.barBottom ? Theme.dp(8) : Theme.dp(8) + Theme.barHeight
        right: Theme.dp(8)
        bottom: root.barBottom ? Theme.dp(8) + Theme.barHeight : Theme.dp(8)
    }
    implicitWidth: Theme.dp(420)
    color: "transparent"
    visible: Onyx.panel === "control" && Onyx.isFocused(screen)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "onyx-control-center"

    Process {
        id: brightnessProcess
        command: ["brightnessctl", "-m"]
        running: root.visible
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                if (parts.length >= 4) {
                    const value = parseInt(parts[3]);
                    if (!isNaN(value))
                        root.brightnessValue = value;
                }
            }
        }
    }

    Timer {
        id: scanTimer
        interval: 8000
        onTriggered: {
            if (root.wifiDevice)
                root.wifiDevice.scannerEnabled = false;
            if (root.btAdapter)
                root.btAdapter.discovering = false;
        }
    }

    Timer {
        id: powerTimer
        interval: 3000
        onTriggered: root.pendingPower = ""
    }

    PanelSurface {
        anchors.fill: parent
        radius: Theme.radiusLarge
        fill: Theme.panel
        accentEdge: true
        accentWidth: 1

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(12)
            spacing: Theme.dp(10)

            Row {
                id: headerRow

                width: parent.width
                spacing: Theme.dp(8)

                Column {
                    width: parent.width - Theme.dp(74)
                    spacing: 1

                    Text {
                        text: "ONYX / CONTROL"
                        color: Theme.accent
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                        font.letterSpacing: 1.4
                    }

                    Text {
                        text: "Control center"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(15)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: Onyx.gamingActive ? "Gaming mode · reduced services" : (Backend.connected ? "Onyx core connected" : "Onyx core unavailable")
                        color: Onyx.gamingActive ? Theme.warning : Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }
                }

                IconButton {
                    icon: "preferences-system-symbolic"
                    fallback: "preferences-system"
                    onClicked: Onyx.openSettings("general")
                }

                IconButton {
                    glyph: "×"
                    danger: true
                    onClicked: Onyx.closePanels()
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            Flickable {
                width: parent.width
                height: parent.height - headerRow.height - Theme.dp(33)
                clip: true
                contentWidth: width
                contentHeight: content.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                Column {
                    id: content
                    width: parent.width
                    spacing: Theme.dp(12)

                    Grid {
                        width: parent.width
                        columns: 3
                        spacing: Theme.dp(7)

                        Repeater {
                            model: Settings.controlCenterTiles || []

                            Rectangle {
                                readonly property string tileId: modelData
                                width: (content.width - Theme.dp(14)) / 3
                                height: Theme.dp(62)
                                radius: Theme.radius
                                color: root.tileActive(tileId) ? Theme.accentSoft : (tileHover.containsMouse ? Theme.hover : Theme.surfaceAlt)
                                border.width: 1
                                border.color: root.tileActive(tileId) ? Theme.accentBorder : Theme.border

                                Rectangle {
                                    visible: root.tileActive(tileId)
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 1
                                    height: 1
                                    radius: 1
                                    color: Theme.accent
                                    opacity: 0.7
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: Theme.dp(4)

                                    IconImage {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        implicitSize: Theme.dp(18)
                                        source: Quickshell.iconPath(root.tileIcon(tileId), "preferences-system")
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: root.tileTitle(tileId)
                                        color: root.tileActive(tileId) ? Theme.accent : Theme.fg
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(9)
                                    }
                                }

                                MouseArea {
                                    id: tileHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.tileClick(tileId)
                                }
                            }
                        }
                    }

                    SectionHeader {
                        width: parent.width
                        label: "Audio"
                    }

                    SliderRow {
                        width: parent.width
                        label: "Volume"
                        icon: root.audio && root.audio.muted ? "audio-volume-muted" : "audio-volume-medium"
                        value: root.audio ? root.audio.volume * 100 : 0
                        onMoved: (value) => {
                            if (root.audio)
                                root.audio.volume = value / 100;
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)

                        Repeater {
                            model: [
                                { "label": root.audio && root.audio.muted ? "Unmute" : "Mute", "action": "mute" },
                                { "label": "Mixer", "action": "mixer" }
                            ]

                            Rectangle {
                                width: (content.width - Theme.dp(6)) / 2
                                height: Theme.dp(28)
                                radius: Theme.radiusSmall
                                color: audioHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                                border.width: 1
                                border.color: Theme.border

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: Theme.fg
                                    font.family: Theme.bodyFont
                                    font.pixelSize: Theme.fs(10)
                                }

                                MouseArea {
                                    id: audioHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (modelData.action === "mute") {
                                            if (root.audio)
                                                root.audio.muted = !root.audio.muted;
                                        } else {
                                            Quickshell.execDetached(["pavucontrol"]);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SectionHeader {
                        width: parent.width
                        label: "Display"
                    }

                    SliderRow {
                        width: parent.width
                        label: "Brightness"
                        icon: "display-brightness"
                        value: root.brightnessValue
                        onMoved: (value) => {
                            root.brightnessValue = value;
                            Backend.action("brightness", null, Math.round(value) + "%", null);
                        }
                    }

                    SectionHeader {
                        width: parent.width
                        label: "Power"
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)

                        Repeater {
                            model: [
                                { "id": "power-saver", "label": "Saver", "profile": PowerProfile.PowerSaver, "visible": true },
                                { "id": "balanced", "label": "Balanced", "profile": PowerProfile.Balanced, "visible": true },
                                { "id": "performance", "label": "Performance", "profile": PowerProfile.Performance, "visible": PowerProfiles.hasPerformanceProfile }
                            ]

                            Rectangle {
                                visible: modelData.visible
                                width: visible ? (content.width - Theme.dp(12)) / 3 : 0
                                height: Theme.dp(28)
                                radius: Theme.radiusSmall
                                color: PowerProfiles.profile === modelData.profile ? Theme.accentSoft : (profileHover.containsMouse ? Theme.hover : Theme.surfaceAlt)
                                border.width: 1
                                border.color: PowerProfiles.profile === modelData.profile ? Theme.accentBorder : Theme.border

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: PowerProfiles.profile === modelData.profile ? Theme.accent : Theme.fg
                                    font.family: Theme.bodyFont
                                    font.pixelSize: Theme.fs(9)
                                }

                                MouseArea {
                                    id: profileHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: PowerProfiles.profile = modelData.profile
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)

                        Repeater {
                            model: [
                                { "id": "lock", "label": "Lock", "icon": "system-lock-screen" },
                                { "id": "logout", "label": "Log out", "icon": "system-log-out" },
                                { "id": "reboot", "label": "Reboot", "icon": "system-reboot" },
                                { "id": "shutdown", "label": "Power off", "icon": "system-shutdown" }
                            ]

                            Rectangle {
                                width: (content.width - Theme.dp(18)) / 4
                                height: Theme.dp(34)
                                radius: Theme.radiusSmall
                                color: root.pendingPower === modelData.id ? Theme.withAlpha(Theme.danger, 0.2) : (powerHover.containsMouse ? Theme.hover : Theme.surfaceAlt)
                                border.width: 1
                                border.color: root.pendingPower === modelData.id ? Theme.danger : Theme.border

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1

                                    IconImage {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        implicitSize: Theme.dp(14)
                                        source: Quickshell.iconPath(modelData.icon, "system-shutdown")
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: root.pendingPower === modelData.id ? "Confirm" : modelData.label
                                        color: Theme.fg
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(8)
                                    }
                                }

                                MouseArea {
                                    id: powerHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.requestPower(modelData.id)
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.border
                    }

                    SectionHeader {
                        width: parent.width
                        label: "Network"
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)

                        Rectangle {
                            width: (content.width - Theme.dp(6)) / 2
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: wifiHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                            border.width: 1
                            border.color: Networking.wifiEnabled ? Theme.accentBorder : Theme.border

                            Row {
                                anchors.centerIn: parent
                                spacing: Theme.dp(5)

                                IconImage {
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: Theme.dp(14)
                                    source: Quickshell.iconPath(Networking.wifiEnabled ? "network-wireless-symbolic" : "network-wireless-offline-symbolic", "network-wireless")
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
                                    color: Theme.fg
                                    font.family: Theme.bodyFont
                                    font.pixelSize: Theme.fs(9)
                                }
                            }

                            MouseArea {
                                id: wifiHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                            }
                        }

                        Rectangle {
                            width: (content.width - Theme.dp(6)) / 2
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: scanHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                            border.width: 1
                            border.color: Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: root.wifiDevice && root.wifiDevice.scannerEnabled ? "Scanning…" : "Scan networks"
                                color: Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(9)
                            }

                            MouseArea {
                                id: scanHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.wifiDevice)
                                        root.wifiDevice.scannerEnabled = true;
                                    scanTimer.restart();
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: Theme.dp(4)
                        visible: Networking.wifiEnabled && root.wifiDevice !== null

                        Repeater {
                            model: root.wifiNetworks.slice(0, 10)

                            Rectangle {
                                width: content.width
                                height: Theme.dp(38)
                                radius: Theme.radiusSmall
                                color: networkHover.containsMouse ? Theme.hover : (modelData.connected ? Theme.accentSoft : "transparent")

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.dp(8)
                                    anchors.rightMargin: Theme.dp(8)
                                    spacing: Theme.dp(7)

                                    IconImage {
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: Theme.dp(15)
                                        source: Quickshell.iconPath(modelData.connected ? "network-wireless-signal-excellent-symbolic" : "network-wireless-signal-good-symbolic", "network-wireless")
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - Theme.dp(70)
                                        text: modelData.name
                                        color: Theme.fg
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(10)
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.connected ? "connected" : (modelData.known ? "saved" : "")
                                        color: Theme.muted
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(8)
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.security === WifiSecurityType.Open ? "" : "🔒"
                                        font.pixelSize: Theme.fs(9)
                                    }
                                }

                                MouseArea {
                                    id: networkHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.connectNetwork(modelData)
                                }

                                Connections {
                                    target: modelData
                                    function onConnectionFailed(reason) {
                                        if (reason === ConnectionFailReason.NoSecrets) {
                                            root.selectedNetwork = modelData;
                                            root.password = "";
                                            passwordInput.text = "";
                                            root.error = "";
                                        } else {
                                            root.error = "Could not connect to " + modelData.name;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)
                        visible: root.selectedNetwork !== null

                        Rectangle {
                            width: parent.width - Theme.dp(86)
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: Theme.surfaceAlt
                            border.width: 1
                            border.color: passwordInput.activeFocus ? Theme.accentBorder : Theme.border

                            TextInput {
                                id: passwordInput
                                anchors.fill: parent
                                anchors.leftMargin: Theme.dp(8)
                                anchors.rightMargin: Theme.dp(8)
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.fg
                                echoMode: TextInput.Password
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.fs(10)
                                onTextChanged: root.password = text
                                onAccepted: root.submitPassword()
                            }

                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.dp(8)
                                verticalAlignment: Text.AlignVCenter
                                visible: passwordInput.text.length === 0
                                text: root.selectedNetwork ? "Password for " + root.selectedNetwork.name : ""
                                color: Theme.muted
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(9)
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            width: Theme.dp(78)
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "Connect"
                                color: Theme.onAccent
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(9)
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.submitPassword()
                            }
                        }
                    }

                    Text {
                        visible: root.error !== ""
                        width: parent.width
                        text: root.error
                        color: Theme.danger
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                        wrapMode: Text.WordWrap
                    }

                    SectionHeader {
                        width: parent.width
                        label: "Bluetooth"
                        visible: root.btAdapter !== null
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)
                        visible: root.btAdapter !== null

                        Rectangle {
                            width: (content.width - Theme.dp(6)) / 2
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: btHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                            border.width: 1
                            border.color: root.btAdapter && root.btAdapter.enabled ? Theme.accentBorder : Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: root.btAdapter && root.btAdapter.enabled ? "Bluetooth on" : "Bluetooth off"
                                color: Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(9)
                            }

                            MouseArea {
                                id: btHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.btAdapter)
                                        root.btAdapter.enabled = !root.btAdapter.enabled;
                                }
                            }
                        }

                        Rectangle {
                            width: (content.width - Theme.dp(6)) / 2
                            height: Theme.dp(30)
                            radius: Theme.radiusSmall
                            color: btScanHover.containsMouse ? Theme.hover : Theme.surfaceAlt
                            border.width: 1
                            border.color: Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: root.btAdapter && root.btAdapter.discovering ? "Scanning…" : "Scan devices"
                                color: Theme.fg
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fs(9)
                            }

                            MouseArea {
                                id: btScanHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.btAdapter)
                                        root.btAdapter.discovering = true;
                                    scanTimer.restart();
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: Theme.dp(4)
                        visible: root.btAdapter !== null && root.btAdapter.enabled

                        Repeater {
                            model: root.btDevices.slice(0, 8)

                            Rectangle {
                                width: content.width
                                height: Theme.dp(36)
                                radius: Theme.radiusSmall
                                color: btDeviceHover.containsMouse ? Theme.hover : "transparent"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.dp(8)
                                    anchors.rightMargin: Theme.dp(8)
                                    spacing: Theme.dp(7)

                                    IconImage {
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: Theme.dp(14)
                                        source: Quickshell.iconPath(modelData.icon || "bluetooth", "bluetooth")
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - Theme.dp(64)
                                        text: modelData.name || modelData.deviceName || "Device"
                                        color: Theme.fg
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(10)
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.connected ? "connected" : (modelData.paired ? "paired" : "")
                                        color: Theme.muted
                                        font.family: Theme.bodyFont
                                        font.pixelSize: Theme.fs(8)
                                    }
                                }

                                MouseArea {
                                    id: btDeviceHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData.connected = !modelData.connected
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.player !== null
                        text: "Media"
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        visible: root.player !== null
                        width: parent.width
                        height: Theme.dp(64)
                        radius: Theme.radius
                        color: Theme.surfaceAlt
                        border.width: 1
                        border.color: Theme.border

                        Row {
                            anchors.fill: parent
                            anchors.margins: Theme.dp(8)
                            spacing: Theme.dp(8)

                            Rectangle {
                                width: Theme.dp(44)
                                height: Theme.dp(44)
                                radius: Theme.radiusSmall
                                color: Theme.surfaceHigh
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - Theme.dp(130)
                                spacing: 1

                                Text {
                                    width: parent.width
                                    text: root.player ? (root.player.trackTitle || "Unknown title") : ""
                                    color: Theme.fg
                                    font.family: Theme.bodyFont
                                    font.pixelSize: Theme.fs(11)
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: root.player ? (root.player.trackArtist || "") : ""
                                    color: Theme.muted
                                    font.family: Theme.bodyFont
                                    font.pixelSize: Theme.fs(9)
                                    elide: Text.ElideRight
                                }
                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.dp(6)

                                IconImage {
                                    implicitSize: Theme.dp(16)
                                    source: Quickshell.iconPath("media-skip-backward-symbolic", "media-skip-backward")
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.player && root.player.canGoPrevious)
                                                root.player.previous();
                                        }
                                    }
                                }

                                IconImage {
                                    implicitSize: Theme.dp(18)
                                    source: Quickshell.iconPath(root.player && root.player.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", "media-playback-start")
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.player)
                                                root.player.isPlaying = !root.player.isPlaying;
                                        }
                                    }
                                }

                                IconImage {
                                    implicitSize: Theme.dp(16)
                                    source: Quickshell.iconPath("media-skip-forward-symbolic", "media-skip-forward")
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.player && root.player.canGoNext)
                                                root.player.next();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: "Appearance"
                        color: Theme.muted
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                        font.weight: Font.DemiBold
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.dp(6)

                        Repeater {
                            model: [
                                { "id": "obsidian", "color": "#d7dde5" },
                                { "id": "ruby", "color": "#e5484d" },
                                { "id": "purple", "color": "#a78bfa" },
                                { "id": "cream", "color": "#8a5a2b" },
                                { "id": "titanium", "color": "#9aa7b5" }
                            ]

                            Rectangle {
                                width: (content.width - Theme.dp(24)) / 5
                                height: Theme.dp(34)
                                radius: Theme.radiusSmall
                                color: Settings.theme === modelData.id ? Theme.surfaceHigh : Theme.surfaceAlt
                                border.width: 1
                                border.color: Settings.theme === modelData.id ? Theme.accent : Theme.border

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Theme.dp(16)
                                    height: Theme.dp(16)
                                    radius: width / 2
                                    color: modelData.color
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Settings.setTheme(modelData.id)
                                }
                            }
                        }
                    }

                    ChoiceRow {
                        width: parent.width
                        label: "Performance mode"
                        options: [
                            { "value": "balanced", "label": "Balanced" },
                            { "value": "visual", "label": "Visual" },
                            { "value": "gaming", "label": "Gaming" }
                        ]
                        value: Settings.mode
                        onSelected: (value) => Settings.setMode(value)
                    }

                    ToggleRow {
                        width: parent.width
                        label: "Desktop widgets"
                        description: "Show the widget board on the desktop"
                        checked: Settings.widgetsEnabled
                        onToggled: (value) => Settings.set("widgetsEnabled", value)
                    }

                    ToggleRow {
                        width: parent.width
                        label: "Auto gaming mode"
                        description: "Reduce services for fullscreen games"
                        checked: Settings.gamingAuto
                        onToggled: (value) => Settings.set("gamingAuto", value)
                    }

                    ActionRow {
                        width: parent.width
                        label: "Wallpaper"
                        description: Wallpaper.current ? Wallpaper.name(Wallpaper.current) : "No wallpaper selected"
                        buttonText: "Manage"
                        onClicked: Onyx.openSettings("wallpaper")
                    }

                    ActionRow {
                        width: parent.width
                        label: "Widget board"
                        description: Widgets.activeLayoutName + " · " + Widgets.activeLayout.length + " widgets"
                        buttonText: "Edit"
                        onClicked: {
                            Onyx.openPanel("dashboard");
                            Onyx.editWidgets = true;
                        }
                    }

                    ActionRow {
                        width: parent.width
                        label: "Onyx settings"
                        description: "Bar, theme, launcher and system options"
                        buttonText: "Open"
                        onClicked: Onyx.openSettings("general")
                    }

                    ActionRow {
                        width: parent.width
                        label: "System updates"
                        description: Backend.updates && Backend.updates.packages && Backend.updates.packages.length > 0
                            ? Backend.updates.packages.length + " package updates available"
                            : (Backend.updates ? "No package updates available" : "Update status unavailable")
                        buttonText: "Review"
                        onClicked: Onyx.openSettings("updates")
                    }
                }
            }
        }
    }

    function tileTitle(id) {
        const titles = {
            "wifi": "Wi-Fi",
            "bluetooth": "Bluetooth",
            "dnd": "Do not disturb",
            "gaming": "Gaming",
            "widgets": "Widgets",
            "settings": "Settings",
            "theme": "Theme",
            "lock": "Lock"
        };
        return titles[id] || id;
    }

    function tileIcon(id) {
        const icons = {
            "wifi": Networking.wifiEnabled ? "network-wireless-symbolic" : "network-wireless-offline-symbolic",
            "bluetooth": root.btAdapter && root.btAdapter.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic",
            "dnd": Notifications.dnd ? "notifications-disabled-symbolic" : "notifications-symbolic",
            "gaming": "applications-games-symbolic",
            "widgets": "view-grid-symbolic",
            "settings": "preferences-system-symbolic",
            "theme": "preferences-desktop-theme-symbolic",
            "lock": "system-lock-screen-symbolic"
        };
        return icons[id] || "preferences-system";
    }

    function tileActive(id) {
        switch (id) {
        case "wifi":
            return Networking.wifiEnabled;
        case "bluetooth":
            return root.btAdapter !== null && root.btAdapter.enabled;
        case "dnd":
            return Notifications.dnd;
        case "gaming":
            return Settings.gamingAuto;
        case "widgets":
            return Settings.widgetsEnabled;
        case "theme":
            return Settings.theme !== "obsidian";
        case "lock":
            return Onyx.lockRequested;
        default:
            return false;
        }
    }

    function tileClick(id) {
        switch (id) {
        case "wifi":
            Networking.wifiEnabled = !Networking.wifiEnabled;
            break;
        case "bluetooth":
            if (root.btAdapter)
                root.btAdapter.enabled = !root.btAdapter.enabled;
            break;
        case "dnd":
            Notifications.toggleDnd();
            break;
        case "gaming":
            Settings.set("gamingAuto", !Settings.gamingAuto);
            break;
        case "widgets":
            Settings.set("widgetsEnabled", !Settings.widgetsEnabled);
            break;
        case "settings":
            Onyx.openSettings("general");
            break;
        case "theme":
            Onyx.openSettings("appearance");
            break;
        case "lock":
            Onyx.lock();
            break;
        }
    }

    function connectNetwork(network) {
        if (!network)
            return ;

        if (network.connected) {
            network.disconnect();
            return ;
        }
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
            return ;
        }
        root.selectedNetwork = network;
        root.password = "";
        passwordInput.text = "";
        root.error = "";
        passwordInput.forceActiveFocus();
    }

    function submitPassword() {
        if (!root.selectedNetwork || root.password.length === 0)
            return ;

        root.selectedNetwork.connectWithPsk(root.password);
        root.selectedNetwork = null;
        root.password = "";
        passwordInput.text = "";
    }

    function requestPower(id) {
        if (id === "lock") {
            Onyx.lock();
            return ;
        }
        if (root.pendingPower !== id) {
            root.pendingPower = id;
            powerTimer.restart();
            return ;
        }
        root.pendingPower = "";
        Onyx.power(id);
    }
}
