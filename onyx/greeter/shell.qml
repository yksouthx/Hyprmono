import QtQuick
import Quickshell
import Quickshell.Services.Greetd

ShellRoot {
    id: greeter

    FloatingWindow {
        id: window

        visible: true
        fullscreen: true
        color: "#040507"
        title: "ONYX"

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        Rectangle {
            anchors.fill: parent
            color: "#040507"

            // A restrained grid keeps the greeter visually tied to the shell
            // without loading images or extra processes.
            Repeater {
                model: 12
                Rectangle {
                    x: Math.round(window.width * index / 12)
                    y: 0
                    width: 1
                    height: window.height
                    color: Qt.rgba(1, 1, 1, 0.018)
                }
            }

            Column {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 4

                Text {
                    text: "ONYX"
                    color: "#f5f7fa"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 22
                    font.letterSpacing: 5
                }

                Text {
                    text: "A quiet desktop"
                    color: "#8f98a3"
                    font.family: "Noto Sans"
                    font.pixelSize: 11
                }
            }

            Column {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 2

                Text {
                    anchors.right: parent.right
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: "#f5f7fa"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 22
                }

                Text {
                    anchors.right: parent.right
                    text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                    color: "#8f98a3"
                    font.family: "Noto Sans"
                    font.pixelSize: 11
                }
            }

            Rectangle {
                id: card

                anchors.centerIn: parent
                width: Math.min(380, parent.width - 48)
                height: cardContent.implicitHeight + 52
                radius: 18
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#1d2127" }
                    GradientStop { position: 1.0; color: "#0b0d10" }
                }
                border.width: 1
                border.color: "#2b3037"

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 1
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 1
                    height: 1
                    color: "#d7dde5"
                    opacity: 0.8
                }

                Column {
                    id: cardContent

                    anchors.fill: parent
                    anchors.margins: 26
                    spacing: 12

                    Text {
                        text: "ONYX / LOGIN"
                        color: "#d7dde5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 8
                        font.letterSpacing: 1.4
                    }

                    Text {
                        text: "Sign in"
                        color: "#f5f7fa"
                        font.family: "Noto Sans"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: Greetd.available ? "Enter your user name to begin." : "greetd is not available."
                        color: "#8f98a3"
                        font.family: "Noto Sans"
                        font.pixelSize: 10
                    }

                    Rectangle {
                        width: parent.width
                        height: 42
                        radius: 8
                        color: "#13161a"
                        border.width: 1
                        border.color: userInput.activeFocus ? "#d7dde5" : "#2b3037"

                        TextInput {
                            id: userInput
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#f5f7fa"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            enabled: Greetd.state === GreetdState.Inactive
                            onAccepted: greeter.submitUser()
                            Component.onCompleted: forceActiveFocus()
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: "User name"
                            color: "#6c7682"
                            font.family: "Noto Sans"
                            font.pixelSize: 11
                            visible: userInput.text.length === 0
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 42
                        radius: 8
                        color: "#13161a"
                        border.width: 1
                        border.color: passwordInput.activeFocus ? "#d7dde5" : "#2b3037"
                        visible: greeter.awaitingPassword

                        TextInput {
                            id: passwordInput
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#f5f7fa"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            echoMode: TextInput.Password
                            passwordCharacter: "•"
                            onAccepted: greeter.submitPassword()
                            onVisibleChanged: if (visible) forceActiveFocus()
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: "Password"
                            color: "#6c7682"
                            font.family: "Noto Sans"
                            font.pixelSize: 11
                            visible: passwordInput.text.length === 0
                        }
                    }

                    Text {
                        width: parent.width
                        text: greeter.message
                        color: greeter.isError ? "#e06c75" : "#8f98a3"
                        font.family: "Noto Sans"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                        visible: text.length > 0
                    }

                    Rectangle {
                        width: parent.width
                        height: 40
                        radius: 8
                        color: submitHover.containsMouse ? "#eef1f5" : "#d7dde5"

                        Text {
                            anchors.centerIn: parent
                            text: greeter.awaitingPassword ? "Unlock" : "Continue"
                            color: "#111111"
                            font.family: "Noto Sans"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: submitHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: greeter.awaitingPassword ? greeter.submitPassword() : greeter.submitUser()
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Hyprland session"
                        color: "#6c7682"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                text: "GREETD · PAM AUTHENTICATION"
                color: "#5a626d"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 9
            }
        }
    }

    property bool awaitingPassword: false
    property bool isError: false
    property string message: ""

    Connections {
        target: Greetd

        function onAuthMessage(text, error, responseRequired, echoResponse) {
            greeter.message = text || "";
            greeter.isError = error === true;
            if (responseRequired) {
                greeter.awaitingPassword = true;
                passwordInput.echoMode = echoResponse ? TextInput.Normal : TextInput.Password;
            }
        }

        function onAuthFailure(text) {
            greeter.awaitingPassword = false;
            greeter.isError = true;
            greeter.message = text || "Authentication failed.";
            passwordInput.text = "";
        }

        function onError(text) {
            greeter.awaitingPassword = false;
            greeter.isError = true;
            greeter.message = text || "greetd error.";
            passwordInput.text = "";
        }

        function onReadyToLaunch() {
            greeter.message = "Starting Hyprland…";
            Greetd.launch(["/usr/local/bin/onyx-session"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland"], true);
        }
    }

    function submitUser() {
        if (!Greetd.available || Greetd.state !== GreetdState.Inactive)
            return ;
        const name = userInput.text.trim();
        if (name.length === 0) {
            greeter.message = "Enter your user name.";
            greeter.isError = true;
            return ;
        }
        greeter.message = "";
        greeter.isError = false;
        Greetd.createSession(name);
    }

    function submitPassword() {
        if (!greeter.awaitingPassword)
            return ;
        Greetd.respond(passwordInput.text);
        passwordInput.text = "";
    }
}
