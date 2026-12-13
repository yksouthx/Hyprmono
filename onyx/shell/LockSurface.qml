import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs

WlSessionLockSurface {
    id: surface

    property string password: ""
    property string message: "Enter your password"
    property bool authenticating: false

    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }

    PamContext {
        id: pam

        config: "login"
        user: Quickshell.env("USER") || ""

        onPamMessage: {
            if (pam.responseRequired)
                pam.respond(surface.password);

        }
        onCompleted: (result) => {
            surface.authenticating = false;
            if (result === PamResult.Success) {
                pam.active = false;
                surface.password = "";
                passwordInput.text = "";
                Onyx.unlock();
            } else {
                surface.password = "";
                passwordInput.text = "";
                surface.message = "Authentication failed";
            }
        }
        onError: {
            surface.authenticating = false;
            surface.password = "";
            passwordInput.text = "";
            surface.message = "Authentication is unavailable";
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg

        Image {
            anchors.fill: parent
            source: Wallpaper.current ? "file://" + encodeURI(Wallpaper.current) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: source !== ""
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.58)
        }

        Column {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: Theme.dp(36)
            spacing: Theme.dp(3)

            Text {
                text: "ONYX"
                color: "#ffffff"
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(15)
                font.letterSpacing: 5
            }

            Text {
                text: "LOCKED SESSION"
                color: Qt.rgba(1, 1, 1, 0.42)
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(8)
                font.letterSpacing: 1.6
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Theme.dp(18)
            width: Math.min(parent.width - Theme.dp(48), Theme.dp(420))

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: "#ffffff"
                font.family: Theme.displayFont
                font.pixelSize: Theme.fs(78)
                font.weight: Font.Light
                font.letterSpacing: 1.2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "dddd, d MMMM").toUpperCase()
                color: Qt.rgba(1, 1, 1, 0.68)
                font.family: Theme.monoFont
                font.pixelSize: Theme.fs(10)
                font.letterSpacing: 1.3
            }

            Rectangle {
                width: parent.width
                height: Theme.dp(50)
                radius: Theme.radius
                color: Qt.rgba(0, 0, 0, 0.42)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.1) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.42) }
                }
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.2)

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 1
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.12)
                }

                TextInput {
                    id: passwordInput

                    anchors.fill: parent
                    anchors.leftMargin: Theme.dp(16)
                    anchors.rightMargin: Theme.dp(16)
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#ffffff"
                    font.family: Theme.monoFont
                    font.pixelSize: Theme.fs(14)
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    selectionColor: Theme.accent
                    enabled: !surface.authenticating
                    onTextChanged: surface.password = text
                    onAccepted: surface.submit()
                    Component.onCompleted: forceActiveFocus()
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.dp(16)
                    text: "Password"
                    color: Qt.rgba(1, 1, 1, 0.38)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fs(13)
                    visible: passwordInput.text.length === 0
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: surface.message
                color: surface.message === "Authentication failed" ? Theme.danger : Qt.rgba(1, 1, 1, 0.62)
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fs(12)
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.dp(8)

                Repeater {
                    model: [
                        { "label": "Lock", "action": "" },
                        { "label": "Suspend", "action": "suspend" },
                        { "label": "Reboot", "action": "reboot" },
                        { "label": "Power off", "action": "shutdown" }
                    ]

                    Rectangle {
                        required property var modelData
                        width: label.implicitWidth + Theme.dp(20)
                        height: Theme.dp(32)
                        radius: height / 2
                        color: hover.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)

                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: modelData.label
                            color: "#ffffff"
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fs(11)
                        }

                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.action === "")
                                    passwordInput.forceActiveFocus();
                                else
                                    Onyx.power(modelData.action);
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.dp(36)
            text: "ONYX / SECURE"
            color: Qt.rgba(1, 1, 1, 0.3)
            font.family: Theme.monoFont
            font.pixelSize: Theme.fs(8)
            font.letterSpacing: 1.5
        }
    }

    function submit() {
        if (surface.authenticating || surface.password.length === 0)
            return ;

        surface.authenticating = true;
        surface.message = "Checking…";
        pam.active = true;
    }
}
