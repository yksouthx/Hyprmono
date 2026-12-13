import QtQuick
import "../controls"
import qs

PageShell {
    id: root

    readonly property var grub: Backend.grub || ({})
    readonly property var partitions: root.grub.partitions || []
    readonly property var entries: root.grub.entries || []
    readonly property var kernels: root.grub.kernels || []
    readonly property var warnings: root.grub.warnings || []
    readonly property var efi: root.grub.efi || ({})

    property string timeoutInput: "5"
    property string defaultInput: ""
    property string pendingAction: ""
    property string pendingLabel: ""
    property string pendingValue: ""
    property string error: ""

    title: "GRUB"
    subtitle: "Read-only inspection first. Every modification needs confirmation and creates a backup."

    Component.onCompleted: {
        Backend.requestGrub();
        root.syncInputs();
    }

    Connections {
        target: Backend
        function onGrubChanged() {
            root.syncInputs();
        }
    }

    Rectangle {
        width: parent.width
        height: visible ? Theme.dp(74) : 0
        visible: root.pendingAction !== ""
        radius: Theme.radius
        color: Theme.withAlpha(Theme.warning, 0.12)
        border.width: 1
        border.color: Theme.withAlpha(Theme.warning, 0.5)

        Column {
            anchors.fill: parent
            anchors.margins: Theme.dp(10)
            spacing: 5

            Text {
                text: "Confirm: " + root.pendingLabel
                color: Theme.warning
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(11)
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                text: "A backup is created before the change. Nothing runs until you press Confirm."
                color: Theme.muted
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(8)
                wrapMode: Text.WordWrap
            }

            Row {
                spacing: Theme.dp(6)

                Rectangle {
                    width: Theme.dp(78)
                    height: Theme.dp(26)
                    radius: Theme.radiusSmall
                    color: Theme.danger

                    Text {
                        anchors.centerIn: parent
                        text: "Confirm"
                        color: "#0b0d10"
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.confirmPending()
                    }
                }

                Rectangle {
                    width: Theme.dp(64)
                    height: Theme.dp(26)
                    radius: Theme.radiusSmall
                    color: Theme.surfaceAlt
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: Theme.fg
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fs(9)
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clearPending()
                    }
                }
            }
        }
    }

    InfoRow {
        width: parent.width
        label: "Bootloader"
        value: root.grub.bootloader ? root.grub.bootloader : "not detected"
        warning: !root.grub.detected
    }

    InfoRow {
        width: parent.width
        label: "Configuration"
        value: root.grub.config_path || "not found"
    }

    InfoRow {
        width: parent.width
        label: "Default entry"
        value: root.grub.default_entry || "not set"
    }

    InfoRow {
        width: parent.width
        label: "Timeout"
        value: root.grub.timeout !== undefined && root.grub.timeout !== null ? (root.grub.timeout + " seconds") : "not set"
    }

    InfoRow {
        width: parent.width
        label: "Resolution"
        value: root.grub.gfxmode || "not configured"
    }

    InfoRow {
        width: parent.width
        label: "Theme"
        value: root.grub.theme || (root.grub.theme_installed ? "ONYX theme installed" : "not configured")
    }

    InfoRow {
        width: parent.width
        label: "Kernels detected"
        value: String(root.kernels.length)
    }

    InfoRow {
        width: parent.width
        label: "Verified entries"
        value: String(root.entries.length)
    }

    InfoRow {
        width: parent.width
        label: "EFI"
        value: root.efi.enabled ? ("present · current " + (root.efi.current_boot || "unknown")) : "not present"
        warning: !root.efi.enabled
    }

    Text {
        width: parent.width
        visible: root.warnings.length > 0
        text: root.warnings.join("  ·  ")
        color: Theme.warning
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        text: "Detected partitions"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Text {
        width: parent.width
        text: "Detected partitions are not assumed bootable. Verified entries come from the active GRUB configuration."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(8)
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: root.partitions

        Rectangle {
            width: parent.width
            height: Theme.dp(42)
            radius: Theme.radiusSmall
            color: Theme.surfaceAlt
            border.width: 1
            border.color: modelData.verified ? Theme.accentBorder : Theme.border

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(9)
                anchors.rightMargin: Theme.dp(9)
                spacing: Theme.dp(8)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(106)
                    text: modelData.device || modelData.name
                    color: Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideMiddle
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(74)
                    text: modelData.fstype || "?"
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(64)
                    text: modelData.mountpoint || ""
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.dp(260)
                    text: modelData.verified ? ("verified " + (modelData.role || "")) : "detected only"
                    color: modelData.verified ? Theme.success : Theme.muted
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(8)
                    elide: Text.ElideRight
                }
            }
        }
    }

    Text {
        text: "Verified boot entries"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: root.entries

        Rectangle {
            width: parent.width
            height: Theme.dp(34)
            radius: Theme.radiusSmall
            color: Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(9)
                anchors.rightMargin: Theme.dp(9)
                spacing: Theme.dp(8)

                Text {
                    width: Theme.dp(28)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.index
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }

                Text {
                    width: parent.width - Theme.dp(80)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.title
                    color: Theme.fg
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(9)
                    elide: Text.ElideRight
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.kind
                    color: Theme.muted
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(8)
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.defaultInput = modelData.index.toString()
            }
        }
    }

    Text {
        text: "Controls"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    TextFieldRow {
        width: parent.width
        label: "Default entry"
        value: root.defaultInput
        placeholder: "GRUB_DEFAULT value or entry number"
        onEdited: (value) => root.defaultInput = value
    }

    ActionRow {
        width: parent.width
        label: "Set default boot entry"
        description: "Backs up /etc/default/grub; regenerating is a separate action"
        buttonText: "Apply"
        onClicked: {
            if (root.defaultInput.trim().length === 0) {
                root.error = "Enter a default entry first.";
                return ;
            }
            root.requestAction("grub-set-default", "set default boot entry to " + root.defaultInput, root.defaultInput);
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Timeout (seconds)"
        value: root.timeoutInput
        placeholder: "0..60"
        onEdited: (value) => root.timeoutInput = value
    }

    ActionRow {
        width: parent.width
        label: "Set GRUB timeout"
        description: "Validates 0..60 seconds and backs up the configuration"
        buttonText: "Apply"
        onClicked: {
            if (!/^[0-9]+$/.test(root.timeoutInput) || parseInt(root.timeoutInput) > 60) {
                root.error = "GRUB timeout must be a number from 0 to 60.";
                return ;
            }
            root.requestAction("grub-set-timeout", "set the GRUB timeout to " + root.timeoutInput + " seconds", root.timeoutInput);
        }
    }

    ActionRow {
        width: parent.width
        label: "Apply ONYX GRUB theme"
        description: "Installs the theme and updates GRUB_THEME; requires a separate regeneration"
        buttonText: "Preview"
        onClicked: root.requestAction("grub-apply-theme", "apply the ONYX GRUB theme", "")
    }

    ActionRow {
        width: parent.width
        danger: true
        label: "Restore previous GRUB visual configuration"
        description: "Restores the latest theme and /etc/default/grub backup"
        buttonText: "Restore"
        onClicked: root.requestAction("grub-remove-theme", "restore the previous GRUB theme", "")
    }

    ActionRow {
        width: parent.width
        danger: true
        label: "Regenerate GRUB configuration"
        description: "Runs grub-mkconfig after backing up grub.cfg; does not remove kernels"
        buttonText: "Regenerate"
        onClicked: root.requestAction("grub-regenerate", "regenerate GRUB configuration", "")
    }

    ActionRow {
        width: parent.width
        label: "Refresh boot inspection"
        description: "Re-read the bootloader, entries, kernels and partitions"
        buttonText: "Refresh"
        onClicked: Backend.requestGrub()
    }

    Text {
        width: parent.width
        visible: root.error !== ""
        text: root.error
        color: Theme.danger
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }

    Text {
        text: "Backups"
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        font.weight: Font.DemiBold
    }

    Repeater {
        model: (root.grub.backups || []).slice(0, 8)

        InfoRow {
            width: parent.width
            label: "Backup"
            value: modelData
        }
    }

    function syncInputs() {
        if (root.grub.timeout !== undefined && root.grub.timeout !== null)
            root.timeoutInput = String(root.grub.timeout);
        if (root.grub.default_entry)
            root.defaultInput = root.grub.default_entry;
    }

    function requestAction(action, label, value) {
        root.error = "";
        root.pendingAction = action;
        root.pendingLabel = label;
        root.pendingValue = value || "";
    }

    function clearPending() {
        root.pendingAction = "";
        root.pendingLabel = "";
        root.pendingValue = "";
    }

    function confirmPending() {
        const action = root.pendingAction;
        const value = root.pendingValue;
        root.clearPending();
        root.error = "";
        Backend.action(action, null, value, null, true);
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 900
        onTriggered: Backend.requestGrub()
    }
}
