import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland
import "../services"
import "../components"

Scope {
    id: root

    property bool locked: false
    property string password: ""
    property string statusMessage: ""
    property bool authenticating: false
    property bool pendingSuspend: false
    property int shakeCount: 0

    function lock() {
        if (locked) return
        password = ""
        statusMessage = ""
        authenticating = false
        locked = true
    }

    function lockAndSuspend() {
        pendingSuspend = true
        if (locked) {
            suspendTimer.restart()
        } else {
            lock()
            // Wait briefly for ext-session-lock-v1 surface commit before suspending
            suspendTimer.restart()
        }
    }

    Timer {
        id: suspendTimer
        interval: 200
        onTriggered: {
            if (!root.pendingSuspend) return
            root.pendingSuspend = false
            Quickshell.execDetached(["systemctl", "suspend"])
        }
    }

    function submitPassword() {
        if (authenticating || password.length === 0) return
        statusMessage = ""
        authenticating = true
        if (pam.active) {
            if (pam.responseRequired) {
                const pw = password
                password = ""
                pam.respond(pw)
            }
        } else {
            if (!pam.start()) {
                authenticating = false
                statusMessage = "Unable to start authentication"
                shakeCount++
            }
        }
    }

    PamContext {
        id: pam
        config: "quickshell"

        onResponseRequiredChanged: {
            if (responseRequired && root.authenticating) {
                const pw = root.password
                root.password = ""
                respond(pw)
            }
        }

        onCompleted: result => {
            root.authenticating = false
            root.password = ""
            if (result === PamResult.Success) {
                root.statusMessage = ""
                root.locked = false
            } else {
                root.statusMessage = pam.message || "Incorrect password"
                root.shakeCount++
            }
        }

        onError: err => {
            root.authenticating = false
            root.password = ""
            root.statusMessage = PamError.toString(err)
            root.shakeCount++
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        surface: WlSessionLockSurface {
            id: surface
            color: Theme.bg0

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.tint(Theme.bg0, Qt.alpha(Theme.accent, 0.06)) }
                    GradientStop { position: 0.55; color: Theme.bg0 }
                    GradientStop { position: 1.0; color: Qt.tint(Theme.bg0, Qt.alpha(Theme.magenta, 0.05)) }
                }
            }

            // Subtle ambient radial glow
            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -80
                width: 560
                height: 560
                radius: 280
                color: Qt.alpha(Theme.accent, 0.045)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: pwField.forceActiveFocus()
            }

            // Center clock + unlock pill
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 28

                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        font.pixelSize: 78
                        font.weight: Font.Light
                        font.letterSpacing: 2
                        color: Theme.fg0
                        text: Clock.time
                    }

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        color: Theme.secondary
                        text: Clock.fullDate
                    }
                }

                // Password card
                Item {
                    id: inputHolder
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 286
                    implicitHeight: 46

                    property real shakeOffset: 0
                    transform: Translate { x: inputHolder.shakeOffset }

                    Connections {
                        target: root
                        function onShakeCountChanged() {
                            shakeAnim.restart()
                            pwField.forceActiveFocus()
                        }
                    }

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: inputHolder; property: "shakeOffset"; to: -10; duration: 45; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: inputHolder; property: "shakeOffset"; to: 10; duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: inputHolder; property: "shakeOffset"; to: -6; duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: inputHolder; property: "shakeOffset"; to: 6; duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: inputHolder; property: "shakeOffset"; to: 0; duration: 45; easing.type: Easing.OutQuad }
                    }

                    RectangularShadow {
                        anchors.fill: pwPill
                        radius: pwPill.radius
                        blur: 24
                        offset.y: 8
                        color: Theme.shadowColor
                    }

                    PanelSurface {
                        id: pwPill
                        anchors.fill: parent
                        radius: height / 2
                        color: Qt.alpha(Theme.surface, 0.72)
                        border.color: root.statusMessage.length > 0
                            ? Qt.alpha(Theme.danger, 0.72)
                            : pwField.activeFocus ? Qt.alpha(Theme.accent, 0.65)
                            : Theme.glassBorder

                        RowLayout {
                            anchors { fill: parent; leftMargin: 16; rightMargin: 10 }
                            spacing: 10

                            SymbolIcon {
                                size: 17
                                color: root.authenticating ? Theme.accent : Theme.secondary
                                name: root.authenticating ? "hourglass_top" : "lock"
                            }

                            TextField {
                                id: pwField
                                Layout.fillWidth: true
                                padding: 0
                                background: null
                                enabled: !root.authenticating
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                placeholderText: root.authenticating ? "Verifying…" : "Enter password"
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                color: Theme.fg0
                                placeholderTextColor: Theme.muted
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.background
                                onTextEdited: {
                                    root.password = text
                                    if (root.statusMessage.length > 0) root.statusMessage = ""
                                }
                                onAccepted: root.submitPassword()
                                Keys.onEscapePressed: {
                                    root.password = ""
                                    root.statusMessage = ""
                                }

                                Connections {
                                    target: root
                                    function onPasswordChanged() {
                                        if (pwField.text !== root.password) {
                                            pwField.text = root.password
                                            pwField.cursorPosition = pwField.text.length
                                        }
                                    }
                                    function onAuthenticatingChanged() {
                                        if (!root.authenticating && root.locked) {
                                            Qt.callLater(() => pwField.forceActiveFocus())
                                        }
                                    }
                                }

                                Component.onCompleted: {
                                    text = root.password
                                    forceActiveFocus()
                                }
                            }

                            GlassButton {
                                visible: Niri.hasMultipleLayouts
                                pillHeight: 22
                                label: Niri.keyboardLayoutShort
                                accessibleName: "Switch keyboard layout"
                                onActivated: {
                                    Niri.switchKeyboardLayout()
                                    pwField.forceActiveFocus()
                                }
                            }

                            GlassButton {
                                compact: true
                                pillHeight: 28
                                active: root.password.length > 0
                                enabled: !root.authenticating && root.password.length > 0
                                symbol: "arrow_forward"
                                accessibleName: "Unlock"
                                onActivated: root.submitPassword()
                            }
                        }
                    }
                }

                BarText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.minimumHeight: 18
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.danger
                    opacity: root.statusMessage.length > 0 ? 1 : 0
                    text: root.statusMessage

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.animFast }
                    }
                }
            }

            // Minimal Now Playing pill at bottom if media is active
            PanelSurface {
                visible: Media.hasPlayer
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 32 }
                implicitWidth: Math.min(340, mediaRow.implicitWidth + 28)
                implicitHeight: 42
                radius: height / 2
                color: Qt.alpha(Theme.surface, 0.56)

                RowLayout {
                    id: mediaRow
                    anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                    spacing: 10

                    SymbolIcon {
                        size: 16
                        filled: Media.isPlaying
                        color: Media.isPlaying ? Theme.accent : Theme.muted
                        name: "music_note"
                    }

                    BarText {
                        Layout.fillWidth: true
                        Layout.maximumWidth: 200
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.foreground
                        text: Media.title + (Media.artist ? " · " + Media.artist : "")
                    }

                    GlassButton {
                        compact: true
                        pillHeight: 24
                        enabled: Media.canToggle
                        symbol: Media.isPlaying ? "pause" : "play_arrow"
                        symbolFilled: true
                        accessibleName: Media.isPlaying ? "Pause" : "Play"
                        onActivated: Media.togglePlaying()
                    }
                }
            }
        }
    }
}
