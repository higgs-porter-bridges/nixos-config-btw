import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "../overlays"

PanelWindow {
    id: bar

    required property var modelData
    property bool launcherOpen: false
    property bool controlCenterOpen: false
    property bool powerMenuOpen: false

    signal openLauncher(var output)
    signal toggleNotifications(var output)
    signal toggleControlCenter(var output)
    signal togglePowerMenu(var output)

    screen: modelData
    anchors { top: true; bottom: true; left: true }
    implicitWidth: Theme.barWidth
    exclusiveZone: implicitWidth
    color: "transparent"
    WlrLayershell.namespace: "quickshell-status-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: surface }

    readonly property var activeWorkspace: Niri.activeByOutput[screen.name]
    readonly property bool isFocusedScreen: screen.name === Niri.focusedOutput

    NotificationToasts {
        screen: bar.screen
        showOnOutput: bar.isFocusedScreen
    }

    TooltipWindow {
        id: tooltip
        barWindow: bar
    }

    TrayMenu {
        id: trayMenu
        barWindow: bar
    }

    function handleTooltip(target, text, hovered) {
        if (hovered && !trayMenu.open) tooltip.showFor(target, text)
        else tooltip.hideFor(target)
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        color: Theme.glassBackground
    }

    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: Theme.glassBorder
    }

    Item {
        id: barContent
        anchors { fill: parent; rightMargin: 1; topMargin: 8; bottomMargin: 8 }

        Column {
            id: topSection
            anchors { top: parent.top; left: parent.left; right: parent.right }
            spacing: 8

            BarGlyphButton {
                glyph: ""
                glyphSize: 17
                active: bar.launcherOpen || Niri.overviewOpen
                accessibleName: "Open application launcher"
                tooltipText: "Applications (Mod+D) · Right-click for Overview"
                onActivated: bar.openLauncher(bar.screen)
                onSecondaryActivated: Niri.toggleOverview()
                onTooltipHoverChanged: (t, txt, h) => bar.handleTooltip(t, txt, h)
            }

            Column {
                id: workspaceCol
                width: parent.width
                spacing: 3

                WheelHandler {
                    onWheel: event => {
                        if (event.angleDelta.y > 0) Niri.focusWorkspaceUp()
                        else if (event.angleDelta.y < 0) Niri.focusWorkspaceDown()
                    }
                }

                Repeater {
                    model: Niri.workspaces.filter(w => w.output === bar.screen.name)
                    delegate: Item {
                        id: wsItem
                        required property var modelData
                        readonly property bool active: modelData.id === bar.activeWorkspace
                        readonly property bool occupied: !!Niri.occupiedWorkspaces[modelData.id]
                        readonly property bool urgent: !!Niri.urgentWorkspaces[modelData.id]

                        width: workspaceCol.width
                        height: 26

                        Accessible.role: Accessible.Button
                        Accessible.name: "Workspace " + modelData.idx
                        Accessible.checkable: true
                        Accessible.checked: active
                        Accessible.onPressAction: Niri.focusWorkspace(modelData.id)

                        HoverHandler {
                            id: wsHover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: Niri.focusWorkspace(wsItem.modelData.id)
                        }

                        // Active/hover pill
                        Rectangle {
                            anchors.centerIn: parent
                            width: 24
                            height: wsItem.active ? 24 : 22
                            radius: Theme.radiusSm
                            color: {
                                if (wsItem.active) return Qt.alpha(Theme.surface, 0.85)
                                if (wsItem.urgent) return Qt.alpha(Theme.warning, 0.22)
                                if (wsHover.hovered) return Qt.alpha(Theme.fg0, 0.10)
                                return "transparent"
                            }
                            border.width: wsItem.active ? 1 : 0
                            border.color: wsItem.urgent ? Qt.alpha(Theme.warning, 0.6) : Theme.glassSubtleBorder

                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                            Behavior on height {
                                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                        }

                        // Subtle occupied / urgent indicator bar on left edge
                        Rectangle {
                            anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                            width: 2.5
                            height: wsItem.active ? 12 : (wsItem.occupied || wsItem.urgent ? 5 : 0)
                            radius: 1.5
                            opacity: wsItem.active || wsItem.occupied || wsItem.urgent ? 1 : 0
                            color: wsItem.urgent ? Theme.warning : wsItem.active ? Theme.accent : Qt.alpha(Theme.secondary, 0.65)

                            Behavior on height {
                                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                        }

                        BarText {
                            anchors.centerIn: parent
                            font.pixelSize: 12
                            font.weight: wsItem.active ? Font.Bold : Font.Medium
                            text: wsItem.modelData.idx
                            color: wsItem.urgent ? Theme.warning
                                 : wsItem.active ? Theme.accent
                                 : wsItem.occupied ? Theme.foreground
                                 : Theme.muted

                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: titleBox
            readonly property real centerY: barContent.height / 2
            readonly property real topClearance: centerY - (topSection.height + 14)
            readonly property real bottomClearance: (barContent.height - bottomSection.height - 14) - centerY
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
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Qt.alpha(Theme.foreground, 0.88)
                text: Niri.windowTitles[Niri.windowByWorkspace[bar.activeWorkspace]] ?? ""
            }
        }

        StatusCluster {
            id: bottomSection
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            panel: bar
            compact: bar.height < 700
            controlCenterOpen: bar.controlCenterOpen
            powerMenuOpen: bar.powerMenuOpen
            onToggleControlCenter: {
                tooltip.hide()
                bar.toggleControlCenter(bar.screen)
            }
            onToggleNotifications: {
                tooltip.hide()
                bar.toggleNotifications(bar.screen)
            }
            onTogglePowerMenu: {
                tooltip.hide()
                bar.togglePowerMenu(bar.screen)
            }
            onTooltipHoverChanged: (t, txt, h) => bar.handleTooltip(t, txt, h)
            onTrayMenuRequested: (target, handle, title) => {
                tooltip.hide()
                trayMenu.openFor(target, handle, title)
            }
        }
    }
}
