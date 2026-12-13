import QtQuick
import Quickshell
import "../controls"
import qs

PageShell {
    id: root

    readonly property var report: Backend.updates
    readonly property var settingsBackend: Backend.coreSettings && Backend.coreSettings.backend ? Backend.coreSettings.backend : ({})
    readonly property int count: root.report && root.report.packages ? root.report.packages.length : 0
    readonly property bool supported: root.report ? root.report.supported === true : true
    readonly property bool checking: Backend.updateBusy
    property bool confirmInstall: false

    title: "System updates"
    subtitle: "Package updates are checked in the background and installed only with explicit approval."

    Timer {
        id: confirmTimer
        interval: 10000
        onTriggered: root.confirmInstall = false
    }

    Component.onCompleted: Backend.requestUpdates()

    Row {
        width: parent.width
        spacing: Theme.dp(8)

        Rectangle {
            width: Math.max(Theme.dp(84), statusText.implicitWidth + Theme.dp(20))
            height: Theme.dp(24)
            radius: Theme.radiusSmall
            color: root.count > 0 ? Theme.accentSoft : Theme.surfaceAlt
            border.width: 1
            border.color: root.count > 0 ? Theme.accentBorder : Theme.border

            Text {
                id: statusText
                anchors.centerIn: parent
                text: root.checking ? "working" : (root.count > 0 ? root.count + " available" : "up to date")
                color: root.count > 0 ? Theme.accent : Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(8)
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.report && root.report.manager ? root.report.manager + " · " + root.report.distro : "waiting for backend"
            color: Theme.muted
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fs(9)
        }
    }

    Text {
        visible: root.report && !root.supported
        width: parent.width
        text: "This distribution has no supported package manager. Update checks are unavailable; ONYX will not run an unverified command."
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        visible: root.report && root.report.restart_required
        width: parent.width
        text: "A restart is required after installing: " + (root.report && root.report.restart_components ? root.report.restart_components.join(", ") : "")
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    ActionRow {
        width: parent.width
        label: root.checking ? "Checking package repositories…" : "Check for updates now"
        description: root.report && root.report.checked_at > 0 ? "Last check " + new Date(root.report.checked_at * 1000).toLocaleString() : "No check has completed yet"
        buttonText: root.checking ? "Working" : "Check"
        onClicked: {
            if (!root.checking)
                Backend.checkUpdates();
        }
    }

    ActionRow {
        width: parent.width
        visible: root.count > 0
        label: root.confirmInstall ? "Install updates now?" : "Install available updates"
        description: root.report && root.report.download_size_bytes ? "Approximate download " + Backend.formatBytes(root.report.download_size_bytes) + " · review the package list before confirming" : "Review the package list before confirming; the full transaction is logged"
        buttonText: root.confirmInstall ? "Confirm" : "Install"
        danger: root.confirmInstall
        onClicked: {
            if (root.checking)
                return ;
            if (!root.confirmInstall) {
                root.confirmInstall = true;
                confirmTimer.restart();
                return ;
            }
            root.confirmInstall = false;
            confirmTimer.stop();
            Backend.installUpdates();
        }
    }

    Text {
        visible: root.report && !!root.report.last_error
        width: parent.width
        text: root.report ? root.report.last_error : ""
        color: Theme.danger
        font.family: Theme.monoFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        text: "Available packages"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
        visible: root.report !== null
    }

    Column {
        width: parent.width
        spacing: 0
        visible: root.count > 0

        Repeater {
            model: root.report && root.report.packages ? root.report.packages : []

            Rectangle {
                width: parent.width
                height: Theme.dp(34)
                color: index % 2 === 0 ? Theme.surfaceAlt : "transparent"

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.dp(10)
                    anchors.rightMargin: Theme.dp(10)
                    spacing: Theme.dp(8)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Theme.dp(320)
                        text: modelData.name
                        color: Theme.fg
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(9)
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.installed ? modelData.installed + " → " + modelData.available : modelData.available
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fs(8)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    InfoRow {
        width: parent.width
        visible: root.report !== null && root.count === 0 && root.supported
        label: "Packages"
        value: root.report && root.report.checked_at > 0 ? "No updates available" : "Not checked yet"
    }

    ToggleRow {
        width: parent.width
        label: "Background update checks"
        description: "Check asynchronously after login; no package is installed automatically"
        checked: root.settingsBackend.update_check_enabled !== false
        onToggled: (value) => Backend.action("update-enabled", null, value ? "true" : "false", null)
    }

    Text {
        width: parent.width
        text: "Check interval"
        color: Theme.fg
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(12)
    }

    SliderRow {
        width: parent.width
        label: "Hours between checks"
        value: root.settingsBackend.update_check_interval_hours || 6
        from: 1
        to: 48
        step: 1
        suffix: "h"
        onMoved: (value) => Backend.action("update-interval", null, String(Math.round(value)), null)
    }

    Text {
        visible: root.report && root.report.last_operation
        width: parent.width
        text: root.report && root.report.last_operation ? root.report.last_operation.message : ""
        color: root.report && root.report.last_operation && root.report.last_operation.ok ? Theme.success : Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    ActionRow {
        width: parent.width
        visible: root.report && root.report.last_operation && !!root.report.last_operation.log_path
        label: "Update log"
        description: root.report && root.report.last_operation ? root.report.last_operation.log_path : ""
        buttonText: "Open"
        onClicked: {
            if (root.report && root.report.last_operation && root.report.last_operation.log_path)
                Quickshell.execDetached(["xdg-open", root.report.last_operation.log_path]);
        }
    }

    Text {
        width: parent.width
        text: "ONYX never edits repository configuration, and package installation is delegated to the detected system package manager with explicit confirmation. If a transaction fails, the log in " + (root.report && root.report.last_operation ? root.report.last_operation.log_path : "the ONYX state directory") + " is preserved."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
