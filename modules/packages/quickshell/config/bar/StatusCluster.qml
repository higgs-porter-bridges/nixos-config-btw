import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.SystemTray
import "../services"
import "../components"

Column {
    id: column

    required property PanelWindow panel
    required property bool compact
    property bool audioMixerOpen: false
    property bool controlCenterOpen: false
    property bool powerMenuOpen: false

    signal toggleAudioMixer()
    signal toggleControlCenter()
    signal toggleNotifications()
    signal togglePowerMenu()
    signal tooltipHoverChanged(Item target, string text, bool isHovered)
    signal trayMenuRequested(Item target, var menuHandle, string title)

    property bool trayExpanded: false

    spacing: compact ? 4 : 6

    readonly property var device: Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wired)
                               ?? Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wifi)
    readonly property bool wireless: device?.type === DeviceType.Wifi
    readonly property bool wiredHealthy: !!device && !wireless
    readonly property string wifiName: wireless ? (device.networks.values.find(n => n.connected)?.name ?? "Wi-Fi") : ""
    readonly property string networkTooltip: wireless ? ("Wi-Fi: " + wifiName) : device ? ("Ethernet: " + device.name) : "Network disconnected"
    readonly property var trayItems: SystemTray.items.values
    readonly property bool trayCollapsible: trayItems.length > 3

    // Contextual visibility: hide healthy wired ethernet, charged peripherals, idle unmuted mic, and default primary layout
    readonly property bool showNetwork: !wiredHealthy || controlCenterOpen
    readonly property bool showPeripheralBattery: Battery.hasLowPeripheral
    readonly property bool showMic: Audio.sourceReady && (Audio.micInUse || Audio.micMuted)
    readonly property bool showLayout: Niri.hasMultipleLayouts && Niri.keyboardLayoutIndex !== 0

    // System Tray capsule (compact strip, collapsible when > 3 icons)
    Rectangle {
        visible: column.trayItems.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: 30
        height: trayCol.implicitHeight + 6
        radius: Theme.radiusSm
        color: Theme.glassCapsule
        border.width: 1
        border.color: Theme.glassCapsuleBorder
        clip: true

        Behavior on height {
            NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }

        Column {
            id: trayCol
            anchors.centerIn: parent
            width: parent.width
            spacing: 2

            BarGlyphButton {
                visible: column.trayCollapsible
                width: parent.width
                pillSize: 24
                height: 24
                symbol: column.trayExpanded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                glyphSize: 15
                dimmed: !column.trayExpanded
                accessibleName: column.trayExpanded ? "Collapse system tray" : "Expand system tray"
                tooltipText: column.trayExpanded ? "Hide tray" : ("System tray (" + column.trayItems.length + ")")
                onActivated: column.trayExpanded = !column.trayExpanded
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }

            Repeater {
                model: (!column.trayCollapsible || column.trayExpanded) ? column.trayItems : []
                delegate: Item {
                    id: trayDelegate
                    required property var modelData
                    width: trayCol.width
                    height: 24

                    Rectangle {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        radius: 6
                        color: trayHover.hovered ? Qt.alpha(Theme.fg0, 0.11) : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        asynchronous: true
                        smooth: true
                        mipmap: true
                        readonly property int dprSize: Math.max(24, Math.ceil(width * (Screen.devicePixelRatio || 1)))
                        sourceSize: Qt.size(dprSize, dprSize)
                        fillMode: Image.PreserveAspectFit
                        opacity: trayHover.hovered ? 1.0 : 0.78
                        source: trayDelegate.modelData.icon || ""

                        Behavior on opacity {
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                    }

                    HoverHandler {
                        id: trayHover
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            const label = trayDelegate.modelData.tooltipTitle || trayDelegate.modelData.title || trayDelegate.modelData.id
                            if (label) column.tooltipHoverChanged(trayDelegate, label, hovered)
                        }
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        onTapped: {
                            if (trayDelegate.modelData.onlyMenu && trayDelegate.modelData.hasMenu) {
                                column.trayMenuRequested(trayDelegate, trayDelegate.modelData.menu, trayDelegate.modelData.title)
                            } else {
                                trayDelegate.modelData.activate()
                            }
                        }
                    }

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: {
                            if (trayDelegate.modelData.hasMenu) {
                                column.trayMenuRequested(trayDelegate, trayDelegate.modelData.menu, trayDelegate.modelData.title)
                            } else {
                                trayDelegate.modelData.secondaryActivate()
                            }
                        }
                    }

                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        onTapped: trayDelegate.modelData.secondaryActivate()
                    }
                }
            }
        }
    }

    // Active Media album-art micro-pill (only shown when an MPRIS player is active)
    Rectangle {
        id: mediaPill
        visible: Media.hasPlayer
        anchors.horizontalCenter: parent.horizontalCenter
        width: 30
        height: 30
        radius: Theme.radiusSm
        color: Media.isPlaying ? Qt.alpha(Theme.accent, 0.14) : Theme.glassCapsule
        border.width: 1
        border.color: mediaHover.hovered
            ? Qt.alpha(Theme.accent, 0.55)
            : Media.isPlaying
                ? Qt.alpha(Theme.accent, 0.34)
                : Theme.glassCapsuleBorder

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        Accessible.role: Accessible.Button
        Accessible.name: Media.isPlaying ? "Pause media" : "Play media"
        Accessible.onPressAction: Media.togglePlaying()

        readonly property string tooltipLabel: (Media.title || "Media") + (Media.artist ? " — " + Media.artist : "")

        Item {
            id: artFrame
            anchors.centerIn: parent
            width: 24
            height: 24

            RoundedImage {
                id: mediaArt
                anchors.fill: parent
                radius: 5
                source: Media.artUrl
                imageOpacity: Media.isPlaying ? 0.96 : 0.52
            }

            // Fallback symbol when no cover art is available
            SymbolIcon {
                anchors.centerIn: parent
                visible: mediaArt.status !== Image.Ready
                name: Media.isPlaying ? "music_note" : "pause"
                size: 15
                filled: Media.isPlaying
                color: Media.isPlaying ? Theme.accent : Theme.muted
            }

            // Subtle play/pause overlay on hover or while paused over album art
            Rectangle {
                anchors.fill: parent
                radius: 5
                visible: mediaArt.status === Image.Ready
                opacity: mediaHover.hovered || !Media.isPlaying ? 1.0 : 0.0
                color: Qt.alpha(Theme.bg0, mediaHover.hovered ? 0.54 : 0.36)

                Behavior on opacity {
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                SymbolIcon {
                    anchors.centerIn: parent
                    name: Media.isPlaying ? "pause" : "play_arrow"
                    size: 14
                    filled: true
                    color: Theme.fg0
                }
            }
        }

        HoverHandler {
            id: mediaHover
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: column.tooltipHoverChanged(mediaPill, mediaPill.tooltipLabel, hovered)
        }

        onTooltipLabelChanged: {
            if (mediaHover.hovered) column.tooltipHoverChanged(mediaPill, tooltipLabel, true)
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: Media.togglePlaying()
        }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: column.toggleControlCenter()
        }

        WheelHandler {
            onWheel: event => {
                const dir = event.angleDelta.y > 0 ? 1 : event.angleDelta.y < 0 ? -1 : 0
                if (dir > 0) Media.previous()
                else if (dir < 0) Media.next()
            }
        }
    }

    // Secondary keyboard layout micro-badge (hidden on primary layout)
    BarGlyphButton {
        visible: column.showLayout
        pillSize: 28
        height: 24
        label: Niri.keyboardLayoutShort
        labelChip: true
        active: true
        accessibleName: "Keyboard layout " + Niri.keyboardLayoutName
        tooltipText: "Layout: " + Niri.keyboardLayoutName + " · Click to switch"
        onActivated: Niri.switchKeyboardLayout()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // System Controls capsule (Network, Mic, Volume, Notifications)
    Rectangle {
        id: controlsCapsule
        anchors.horizontalCenter: parent.horizontalCenter
        width: 30
        height: controlsCol.implicitHeight + 6
        radius: Theme.radiusSm
        color: Theme.glassCapsule
        border.width: 1
        border.color: Theme.glassCapsuleBorder
        clip: true

        Behavior on height {
            NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }

        Column {
            id: controlsCol
            anchors.centerIn: parent
            width: parent.width
            spacing: 2

            // Network (contextual: shown on Wi-Fi, disconnect, or when Control Center is open)
            BarGlyphButton {
                visible: column.showNetwork
                width: parent.width
                pillSize: 26
                height: 26
                symbol: column.wireless ? "wifi" : column.device ? "lan" : "wifi_off"
                symbolFilled: !!column.device
                glyphSize: 16
                active: column.controlCenterOpen
                danger: !column.device
                dimmed: !column.device
                accessibleName: column.networkTooltip
                tooltipText: column.networkTooltip + " · Control Center"
                onActivated: column.toggleControlCenter()
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }

            // Peripheral Battery (contextual: shown only when a wireless peripheral is <= 25% and not charging)
            BarGlyphButton {
                visible: column.showPeripheralBattery
                width: parent.width
                pillSize: 26
                height: 26
                symbol: Battery.deviceSymbol(Battery.lowestPeripheral)
                symbolFilled: true
                glyphSize: 16
                danger: Battery.isCritical(Battery.lowestPeripheral)
                accentColor: danger ? Theme.danger : Theme.warning
                glyphColor: danger ? Theme.danger : Theme.warning
                level: Battery.lowestPeripheral ? Battery.percent(Battery.lowestPeripheral) / 100 : -1
                badgeVisible: true
                badgeColor: danger ? Theme.danger : Theme.warning
                accessibleName: Battery.lowTooltip || "Low peripheral battery"
                tooltipText: Battery.lowTooltip + " · Control Center"
                onActivated: column.toggleControlCenter()
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }

            // Microphone (contextual: shown only when actively recording or muted)
            BarGlyphButton {
                visible: column.showMic
                width: parent.width
                pillSize: 26
                height: 26
                enabled: Audio.sourceReady
                symbol: Audio.micSymbol
                symbolFilled: Audio.micInUse && !Audio.micMuted
                glyphSize: 16
                dimmed: !Audio.sourceReady || Audio.micMuted
                badgeVisible: Audio.micInUse && !Audio.micMuted
                badgeColor: Theme.danger
                checkable: true
                checked: Audio.micMuted
                accessibleName: Audio.micMuted ? "Unmute microphone" : "Mute microphone"
                tooltipText: Audio.micMuted
                    ? "Microphone muted · Click to unmute"
                    : ("Microphone active (" + Audio.micVolumePercent + "%) · Click to mute")
                onActivated: Audio.toggleMicMute()
                onSecondaryActivated: column.toggleAudioMixer()
                onScrolled: dir => Audio.adjustMicVolume(dir * 0.05)
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }

            // Audio Output (left-click opens Audio Mixer, right-click mutes, scroll adjusts volume)
            BarGlyphButton {
                width: parent.width
                pillSize: 26
                height: 26
                enabled: Audio.sinkReady
                symbol: Audio.volumeSymbol
                symbolFilled: !Audio.muted && Audio.sinkReady && Audio.volume > 0.005
                glyphSize: 16
                active: column.audioMixerOpen
                dimmed: (!Audio.sinkReady || Audio.muted) && !column.audioMixerOpen
                level: Audio.sinkReady && !Audio.muted ? Audio.volume : -1
                checkable: true
                checked: column.audioMixerOpen
                accessibleName: "Audio mixer"
                tooltipText: Audio.muted
                    ? "Volume muted · Click for Mixer · Right-click to unmute"
                    : ("Volume: " + Audio.volumePercent + "% · Click for Mixer · Right-click to mute")
                onActivated: column.toggleAudioMixer()
                onSecondaryActivated: Audio.toggleMute()
                onMiddleActivated: Audio.toggleMute()
                onScrolled: dir => Audio.adjustVolume(dir * 0.05)
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }

            // Notifications (left: toggle center, right/middle: toggle Do Not Disturb)
            BarGlyphButton {
                width: parent.width
                pillSize: 26
                height: 26
                symbol: Notifications.dnd ? "notifications_off" : "notifications"
                symbolFilled: Notifications.unread || Notifications.centerOpen
                glyphSize: 16
                active: Notifications.centerOpen
                dimmed: Notifications.dnd && !Notifications.centerOpen
                badgeVisible: Notifications.unread && !Notifications.dnd && !Notifications.centerOpen
                badgeColor: Theme.accent
                accessibleName: "Notifications"
                tooltipText: Notifications.dnd
                    ? "Do Not Disturb (right-click to disable)"
                    : Notifications.count > 0
                        ? (Notifications.count + " notification" + (Notifications.count === 1 ? "" : "s"))
                        : "No notifications"
                onActivated: column.toggleNotifications()
                onSecondaryActivated: Notifications.toggleDnd()
                onMiddleActivated: Notifications.toggleDnd()
                onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
            }
        }
    }

    // Clock & Date capsule (click opens Control Center, hover shows full date)
    Rectangle {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        width: 30
        height: clockCol.implicitHeight + 12
        radius: Theme.radiusSm
        color: {
            if (column.controlCenterOpen) return clockHover.hovered ? Qt.alpha(Theme.accent, 0.22) : Qt.alpha(Theme.accent, 0.16)
            if (clockHover.hovered) return Qt.alpha(Theme.fg0, 0.10)
            return Theme.glassCapsule
        }
        border.width: 1
        border.color: column.controlCenterOpen ? Qt.alpha(Theme.accent, 0.36) : Theme.glassCapsuleBorder

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        Column {
            id: clockCol
            anchors.centerIn: parent
            width: parent.width
            spacing: 0

            BarText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12
                font.weight: Font.Bold
                font.features: ({ "tnum": 1 })
                lineHeight: 0.92
                color: column.controlCenterOpen ? Theme.accent : Theme.fg0
                text: Clock.hours
            }

            BarText {
                width: parent.width
                topPadding: -2
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12
                font.weight: Font.Medium
                font.features: ({ "tnum": 1 })
                lineHeight: 0.92
                color: column.controlCenterOpen ? Theme.accent : Theme.secondary
                text: Clock.minutes
            }

            Item {
                visible: !column.compact
                width: parent.width
                height: 7

                Rectangle {
                    anchors.centerIn: parent
                    width: 12
                    height: 1
                    color: Theme.glassCapsuleBorder
                }
            }

            BarText {
                visible: !column.compact
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 9
                font.weight: Font.Medium
                font.letterSpacing: 0.3
                color: Theme.muted
                text: Clock.weekdayShort
            }

            BarText {
                visible: !column.compact
                width: parent.width
                topPadding: -1
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.secondary
                text: Clock.dayNumber
            }
        }

        HoverHandler {
            id: clockHover
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: column.tooltipHoverChanged(clockBox, Clock.fullDate + " · Control Center", hovered)
        }
        TapHandler {
            onTapped: column.toggleControlCenter()
        }
    }

    // Power menu trigger anchored quietly at the bottom of the rail
    BarGlyphButton {
        pillSize: 28
        height: 28
        symbol: "power_settings_new"
        glyphSize: 15
        active: column.powerMenuOpen
        danger: true
        dimmed: !column.powerMenuOpen
        accessibleName: "Power menu"
        tooltipText: "Power menu (Mod+X)"
        onActivated: column.togglePowerMenu()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }
}
