import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import "../services"
import "../components"

Scope {
    id: root

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: {
            const target = Niri.screenForFocusedOutput()
            if (target) dialog.screen = target
            passwordInput.clear()
            dialog.forceFocusTimer.restart()
        }
    }

    readonly property var flow: agent.flow
    readonly property bool active: agent.isActive && !!flow

    PanelWindow {
        id: dialog

        property alias forceFocusTimer: focusTimer
        property real animProgress: root.active ? 1 : 0
        Behavior on animProgress {
            NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }

        function submit() {
            if (!root.flow || !root.flow.isResponseRequired) return
            const val = passwordInput.text
            passwordInput.clear()
            root.flow.submit(val)
        }

        function cancel() {
            passwordInput.clear()
            if (root.flow) root.flow.cancelAuthenticationRequest()
        }

        visible: root.active || animProgress > 0
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

        Timer {
            id: focusTimer
            interval: 30
            onTriggered: passwordInput.forceActiveFocus()
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.bg0, 0.30 * dialog.animProgress)
        }

        Item {
            anchors.centerIn: parent
            width: Math.min(420, dialog.width - 32)
            height: card.height
            opacity: dialog.animProgress

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 28
                offset.y: 10
                color: Theme.shadowColor
            }

            PanelSurface {
                id: card
                width: parent.width
                height: contentCol.implicitHeight + 36
                radius: Theme.radiusXl

                ColumnLayout {
                    id: contentCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: Theme.radiusMd
                            color: Qt.alpha(Theme.accent, 0.18)

                            BarText {
                                anchors.centerIn: parent
                                font.family: Theme.fontIcon
                                font.pixelSize: 19
                                font.weight: Font.Normal
                                color: Theme.accent
                                text: "󰒃"
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2

                            BarText {
                                Layout.fillWidth: true
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                text: "Authentication Required"
                            }

                            BarText {
                                Layout.fillWidth: true
                                font.pixelSize: 11
                                font.weight: Font.Normal
                                color: Theme.muted
                                text: root.flow?.actionId ?? ""
                                visible: text.length > 0
                            }
                        }
                    }

                    BarText {
                        Layout.fillWidth: true
                        font.pixelSize: 13
                        font.weight: Font.Normal
                        color: Qt.alpha(Theme.foreground, 0.88)
                        maximumLineCount: 4
                        wrapMode: Text.Wrap
                        text: root.flow?.message || "Enter your password to authorize this action."
                    }

                    // Password field
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 42
                        radius: Theme.radiusMd
                        color: Qt.alpha(Theme.surface, 0.65)
                        border.width: 1
                        border.color: (root.flow?.failed || root.flow?.supplementaryIsError)
                            ? Qt.alpha(Theme.danger, 0.65)
                            : passwordInput.activeFocus ? Qt.alpha(Theme.accent, 0.65)
                            : Theme.glassSubtleBorder

                        TextField {
                            id: passwordInput
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            padding: 0
                            background: null
                            enabled: !!root.flow?.isResponseRequired
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            placeholderText: (root.flow?.inputPrompt || "Password").replace(/:\s*$/, "")
                            font.family: Theme.fontSans
                            font.pixelSize: 14
                            color: Theme.fg0
                            placeholderTextColor: Theme.muted
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.background
                            onAccepted: dialog.submit()
                            Keys.onEscapePressed: dialog.cancel()
                        }
                    }

                    // Supplementary message / error feedback
                    BarText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        color: (root.flow?.failed || root.flow?.supplementaryIsError) ? Theme.danger : Theme.secondary
                        text: root.flow?.supplementaryMessage
                            || (root.flow?.failed ? "Authentication failed. Please try again." : "")
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        GlassButton {
                            pillHeight: 32
                            label: "Cancel"
                            onActivated: dialog.cancel()
                        }

                        GlassButton {
                            pillHeight: 32
                            active: true
                            enabled: !!root.flow?.isResponseRequired
                            label: "Authenticate"
                            onActivated: dialog.submit()
                        }
                    }
                }
            }
        }
    }
}
