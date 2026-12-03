//@ pragma ShellId niri-status-bar
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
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
            anchors { top: true; left: true; right: true }
            implicitHeight: 26
            exclusiveZone: implicitHeight
            color: Palette.background
            WlrLayershell.namespace: "quickshell-status-bar"
            WlrLayershell.keyboardFocus: notifications.openCenter?.panel === barWindow ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            readonly property var activeWorkspace: niri.activeByOutput[screen.name]

            NotificationToasts {
                screen: barWindow.screen
                store: notifications
                showOnOutput: barWindow.screen.name === niri.focusedOutput
                barHeight: barWindow.implicitHeight
            }

            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 1
                color: Palette.bg3
            }

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 12; bottomMargin: 1 }
                spacing: 8

                BarText {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 24
                    horizontalAlignment: Text.AlignHCenter
                    font.family: "0xProto Nerd Font"
                    font.pixelSize: 17
                    text: ""
                    Accessible.role: Accessible.Button
                    Accessible.name: "Open application launcher"
                    Accessible.onPressAction: shell.openLauncher(barWindow.screen)
                    TapHandler { onTapped: shell.openLauncher(barWindow.screen) }
                }

                Row {
                    Repeater {
                        model: niri.workspaces.filter(w => w.output === barWindow.screen.name)
                        Item {
                            id: workspace
                            required property var modelData
                            readonly property bool active: modelData.id === barWindow.activeWorkspace
                            width: Math.max(24, number.implicitWidth + 8)
                            height: barWindow.implicitHeight - 1
                            Accessible.role: Accessible.Button
                            Accessible.name: "Workspace " + modelData.idx
                            Accessible.checkable: true
                            Accessible.checked: active
                            Accessible.onPressAction: niri.focusWorkspace(modelData.id)
                            TapHandler { onTapped: niri.focusWorkspace(workspace.modelData.id) }

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 2
                                height: 18
                                radius: 4
                                color: Palette.surface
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

                Rectangle {
                    visible: windowTitle.text.length > 0
                    implicitWidth: 1
                    implicitHeight: 12
                    color: Palette.border
                }

                BarText {
                    id: windowTitle
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.pixelSize: 13
                    text: niri.windowTitles[niri.windowByWorkspace[barWindow.activeWorkspace]] ?? ""
                }

                StatusRow {
                    Layout.fillHeight: true
                    panel: barWindow
                    store: notifications
                    compact: barWindow.width < 760
                }
            }
        }
    }
}
