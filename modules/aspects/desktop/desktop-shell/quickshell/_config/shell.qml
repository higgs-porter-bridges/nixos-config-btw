//@ pragma ShellId niri-status-bar
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import "Palette.js" as Palette

ShellRoot {
    id: shell
    NiriState { id: niri }
    NotificationStore { id: notifications }

    AppLauncher { id: launcher }
    function openLauncher(output) {
        if (notifications.openCenter) notifications.openCenter.visible = false
        launcher.openOn(output)
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            if (launcher.visible) {
                launcher.visible = false
                return
            }
            shell.openLauncher(Quickshell.screens.find(s => s.name === niri.focusedOutput) ?? Quickshell.screens[0])
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: barWindow
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true }
            implicitWidth: 34
            exclusiveZone: implicitWidth
            color: "transparent"
            WlrLayershell.namespace: "quickshell-status-bar"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: Region { item: surface }

            readonly property var activeWorkspace: niri.activeByOutput[screen.name]

            NotificationToasts {
                screen: barWindow.screen
                store: notifications
                showOnOutput: barWindow.screen.name === niri.focusedOutput
            }

            Rectangle {
                id: surface
                anchors.fill: parent
                color: Qt.alpha(Palette.background, 0.65)
            }

            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 1
                color: Qt.alpha(Palette.border, 0.45)
            }

            Item {
                id: barContent
                anchors { fill: parent; rightMargin: 1; topMargin: 10; bottomMargin: 10 }

                Column {
                    id: topSection
                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    spacing: 8

                    BarText {
                        width: parent.width
                        height: 26
                        horizontalAlignment: Text.AlignHCenter
                        font.family: "0xProto Nerd Font"
                        font.pixelSize: 17
                        text: ""
                        Accessible.role: Accessible.Button
                        Accessible.name: "Open application launcher"
                        Accessible.onPressAction: shell.openLauncher(barWindow.screen)
                        TapHandler { onTapped: shell.openLauncher(barWindow.screen) }
                    }

                    Column {
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: niri.workspaces.filter(w => w.output === barWindow.screen.name)
                            Item {
                                id: workspace
                                required property var modelData
                                readonly property bool active: modelData.id === barWindow.activeWorkspace
                                width: parent.width
                                height: 24
                                Accessible.role: Accessible.Button
                                Accessible.name: "Workspace " + modelData.idx
                                Accessible.checkable: true
                                Accessible.checked: active
                                Accessible.onPressAction: niri.focusWorkspace(modelData.id)
                                TapHandler { onTapped: niri.focusWorkspace(workspace.modelData.id) }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 22
                                    height: 22
                                    radius: 6
                                    color: Qt.alpha(Palette.surface, 0.8)
                                    visible: workspace.active
                                }
                                BarText {
                                    id: number
                                    anchors.centerIn: parent
                                    font.pixelSize: 12
                                    text: workspace.modelData.idx
                                    color: workspace.active ? Palette.accent : Palette.secondary
                                }
                            }
                        }
                    }
                }

                Item {
                    id: titleBox
                    readonly property real centerY: barContent.height / 2
                    readonly property real topClearance: centerY - (topSection.height + 12)
                    readonly property real bottomClearance: (barContent.height - bottomSection.height - 12) - centerY
                    readonly property real maxSpan: Math.max(0, 2 * Math.min(topClearance, bottomClearance))
                    anchors.centerIn: parent
                    width: parent.width
                    height: maxSpan
                    visible: maxSpan >= 24 && windowTitle.text.length > 0
                    clip: true

                    BarText {
                        id: windowTitle
                        anchors.centerIn: parent
                        width: titleBox.height
                        height: titleBox.width
                        rotation: -90
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 13
                        text: niri.windowTitles[niri.windowByWorkspace[barWindow.activeWorkspace]] ?? ""
                    }
                }

                StatusRow {
                    id: bottomSection
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    panel: barWindow
                    store: notifications
                    compact: barWindow.height < 700
                }
            }
        }
    }
}
