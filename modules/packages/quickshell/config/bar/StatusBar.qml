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
    property bool audioMixerOpen: false
    property bool controlCenterOpen: false
    property bool powerMenuOpen: false

    signal openLauncher(var output)
    signal toggleAudioMixer(var output)
    signal toggleNotifications(var output)
    signal toggleControlCenter(var output)
    signal togglePowerMenu(var output)

    screen: modelData
    anchors { top: true; bottom: true; left: true }
    margins { top: Theme.barMargin; bottom: Theme.barMargin; left: 0 }
    implicitWidth: Theme.barWidth
    exclusiveZone: implicitWidth
    color: "transparent"
    WlrLayershell.namespace: "quickshell-status-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region {
        Region {
            x: 0
            y: 0
            width: Math.max(0, bar.width - Theme.barRadius)
            height: bar.height
        }
        Region {
            x: 0
            y: 0
            width: bar.width
            height: bar.height
            radius: Theme.barRadius
        }
    }

    readonly property string screenName: screen?.name ?? ""
    readonly property var activeWorkspace: Niri.activeByOutput[screenName]
    readonly property bool isFocusedScreen: screenName.length > 0 && screenName === Niri.focusedOutput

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
        x: -1
        y: 0
        width: parent.width + 1
        height: parent.height
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: Theme.barRadius
        bottomRightRadius: Theme.barRadius
        color: Theme.glassBackground
        border.width: 1
        border.color: Theme.glassBorder

        Rectangle {
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                topMargin: 1
                bottomMargin: 1
                rightMargin: 1
            }
            topLeftRadius: 0
            bottomLeftRadius: 0
            topRightRadius: Math.max(0, parent.topRightRadius - 1)
            bottomRightRadius: Math.max(0, parent.bottomRightRadius - 1)
            color: "transparent"
            border.width: 1
            border.color: Theme.glassRim
        }
    }

    Item {
        id: barContent
        anchors { fill: parent; topMargin: 6; bottomMargin: 6 }

        Column {
            id: topSection
            anchors { top: parent.top; left: parent.left; right: parent.right }
            spacing: 6

            // Launcher trigger anchored quietly at the top (mirrors bottom power button)
            BarGlyphButton {
                id: launcherBtn
                pillSize: 28
                height: 28
                glyph: ""
                glyphSize: 15
                active: bar.launcherOpen || Niri.overviewOpen
                dimmed: !active && !hovered
                accessibleName: "Open application launcher"
                tooltipText: "Applications (Mod+D) · Right-click for Overview"
                onActivated: bar.openLauncher(bar.screen)
                onSecondaryActivated: Niri.toggleOverview()
                onTooltipHoverChanged: (t, txt, h) => bar.handleTooltip(t, txt, h)
            }

            // Workspaces capsule (sliding active pill + subtle window-count pips)
            Rectangle {
                id: workspaceCapsule
                readonly property var screenWorkspaces: Niri.workspaces.filter(w => w.output === bar.screenName)
                readonly property int activeIndex: screenWorkspaces.findIndex(w => w.id === bar.activeWorkspace)
                readonly property bool activeUrgent: activeIndex >= 0
                    && !!Niri.urgentWorkspaces[screenWorkspaces[activeIndex]?.id]

                anchors.horizontalCenter: parent.horizontalCenter
                width: 30
                height: workspaceCol.implicitHeight + 6
                visible: screenWorkspaces.length > 0
                radius: Theme.radiusSm
                color: Theme.glassCapsule
                border.width: 1
                border.color: Theme.glassCapsuleBorder
                clip: true

                Behavior on height {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }

                // Single sliding active indicator pill
                Rectangle {
                    id: activeWorkspacePill
                    visible: workspaceCapsule.activeIndex >= 0
                    x: 3
                    y: 4 + Math.max(0, workspaceCapsule.activeIndex) * 26
                    width: 24
                    height: 22
                    radius: 6
                    color: workspaceCapsule.activeUrgent
                        ? Qt.alpha(Theme.warning, 0.26)
                        : Qt.alpha(Theme.accent, 0.22)
                    border.width: 1
                    border.color: workspaceCapsule.activeUrgent
                        ? Qt.alpha(Theme.warning, 0.46)
                        : Qt.alpha(Theme.accent, 0.36)

                    Behavior on y {
                        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                }

                Column {
                    id: workspaceCol
                    anchors { top: parent.top; topMargin: 3; left: parent.left; right: parent.right }
                    spacing: 2

                    WheelHandler {
                        onWheel: event => {
                            if (event.angleDelta.y > 0) Niri.focusWorkspaceUp()
                            else if (event.angleDelta.y < 0) Niri.focusWorkspaceDown()
                        }
                    }

                    Repeater {
                        id: workspaceRepeater
                        model: workspaceCapsule.screenWorkspaces
                        delegate: Item {
                            id: wsItem
                            required property var modelData
                            readonly property bool active: modelData.id === bar.activeWorkspace
                            readonly property bool occupied: !!Niri.occupiedWorkspaces[modelData.id]
                            readonly property int windowCount: Niri.workspaceWindowCounts[modelData.id] ?? (occupied ? 1 : 0)
                            readonly property int pipCount: Math.min(windowCount, 4)
                            readonly property bool urgent: !!Niri.urgentWorkspaces[modelData.id]
                            readonly property string activeTitle: Niri.workspaceActiveTitle(modelData.id)
                            readonly property string tooltipLabel: {
                                const base = modelData.name ? modelData.name : ("Workspace " + modelData.idx)
                                const countPart = windowCount > 1 ? (" (" + windowCount + ")") : ""
                                return activeTitle ? (base + countPart + " · " + activeTitle) : (base + countPart)
                            }

                            width: workspaceCol.width
                            height: 24

                            Accessible.role: Accessible.Button
                            Accessible.name: tooltipLabel
                            Accessible.checkable: true
                            Accessible.checked: active
                            Accessible.onPressAction: Niri.focusWorkspace(modelData.id)

                            HoverHandler {
                                id: wsHover
                                cursorShape: Qt.PointingHandCursor
                                onHoveredChanged: bar.handleTooltip(wsItem, wsItem.tooltipLabel, hovered)
                            }
                            onTooltipLabelChanged: {
                                if (wsHover.hovered) bar.handleTooltip(wsItem, tooltipLabel, true)
                            }
                            TapHandler {
                                onTapped: Niri.focusWorkspace(wsItem.modelData.id)
                            }

                            // Hover / inactive-urgent backing pill (active pill slides behind)
                            Rectangle {
                                anchors.centerIn: parent
                                width: 24
                                height: 22
                                radius: 6
                                color: {
                                    if (wsItem.active) return "transparent"
                                    if (wsItem.urgent) return Qt.alpha(Theme.warning, 0.24)
                                    if (wsHover.hovered) return Qt.alpha(Theme.fg0, 0.09)
                                    return "transparent"
                                }

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                            }

                            BarText {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: wsItem.pipCount > 0 ? -2.5 : 0
                                font.pixelSize: 11
                                font.weight: wsItem.active ? Font.Bold : Font.Medium
                                font.features: ({ "tnum": 1 })
                                text: wsItem.modelData.idx
                                opacity: wsItem.active || wsItem.occupied || wsItem.urgent || wsHover.hovered ? 1.0 : 0.55
                                color: wsItem.urgent ? Theme.warning
                                     : wsItem.active ? Theme.accent
                                     : wsItem.occupied ? Theme.foreground
                                     : Theme.muted

                                Behavior on anchors.verticalCenterOffset {
                                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                                Behavior on opacity {
                                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                            }

                            // Tiny window-count pips below workspace number
                            Row {
                                anchors {
                                    horizontalCenter: parent.horizontalCenter
                                    bottom: parent.bottom
                                    bottomMargin: 3
                                }
                                spacing: 2
                                visible: wsItem.pipCount > 0

                                Repeater {
                                    model: wsItem.pipCount
                                    delegate: Rectangle {
                                        required property int index
                                        readonly property bool overflowCap: wsItem.windowCount > 4 && index === 3
                                        width: overflowCap ? 4.5 : 2.5
                                        height: 2.5
                                        radius: 1.25
                                        opacity: wsItem.active ? 0.92 : 0.68
                                        color: wsItem.urgent ? Theme.warning
                                             : wsItem.active ? Theme.accent
                                             : Theme.secondary

                                        Behavior on color {
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }
                                        Behavior on opacity {
                                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: waveSlot
            anchors {
                top: topSection.bottom
                bottom: bottomSection.top
                left: parent.left
                right: parent.right
                topMargin: 16
                bottomMargin: 16
            }

            Item {
                id: waveBox
                property real animProgress: Spectrum.active ? 1.0 : 0.0

                Behavior on animProgress {
                    NumberAnimation {
                        duration: Spectrum.active ? 220 : 380
                        easing.type: Easing.OutCubic
                    }
                }

                anchors.centerIn: parent
                width: parent.width
                height: Math.min(460, waveSlot.height)
                visible: waveSlot.height >= 48 && (Spectrum.active || animProgress > 0.001)

                ShaderEffect {
                    id: audioWave
                    anchors.fill: parent

                    readonly property vector2d resolution: Qt.vector2d(width, height)
                    readonly property real time: Spectrum.time
                    readonly property real progress: waveBox.animProgress
                    readonly property real energy: Spectrum.energy
                    readonly property vector4d bands0: Spectrum.bands0
                    readonly property vector4d bands1: Spectrum.bands1
                    readonly property vector4d bands2: Spectrum.bands2
                    readonly property vector4d bands3: Spectrum.bands3
                    readonly property color colorPeak: Theme.fg0
                    readonly property color colorMid: Theme.fg2
                    readonly property color colorDim: Theme.fg3
                    readonly property color colorAccent: Theme.accent

                    fragmentShader: Qt.resolvedUrl("../shaders/audio_wave.frag.qsb")
                }

                readonly property string tooltipLabel: (Media.title || "Playing") + (Media.artist ? " — " + Media.artist : "")

                HoverHandler {
                    id: waveHover
                    cursorShape: Media.hasPlayer ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onHoveredChanged: {
                        if (Media.hasPlayer) {
                            bar.handleTooltip(waveBox, waveBox.tooltipLabel, hovered)
                        } else if (!hovered) {
                            bar.handleTooltip(waveBox, "", false)
                        }
                    }
                }
                onTooltipLabelChanged: {
                    if (waveHover.hovered && Media.hasPlayer) {
                        bar.handleTooltip(waveBox, tooltipLabel, true)
                    }
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: if (Media.hasPlayer) Media.togglePlaying()
                }

                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: {
                        tooltip.hide()
                        bar.toggleControlCenter(bar.screen)
                    }
                }

                WheelHandler {
                    onWheel: event => {
                        const dir = event.angleDelta.y > 0 ? 1 : event.angleDelta.y < 0 ? -1 : 0
                        if (dir !== 0) Audio.adjustVolume(dir * 0.05)
                    }
                }
            }
        }

        StatusCluster {
            id: bottomSection
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            panel: bar
            compact: bar.height < 700
            audioMixerOpen: bar.audioMixerOpen
            controlCenterOpen: bar.controlCenterOpen
            powerMenuOpen: bar.powerMenuOpen
            onToggleAudioMixer: {
                tooltip.hide()
                bar.toggleAudioMixer(bar.screen)
            }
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
