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
    property bool controlCenterOpen: false
    property bool powerMenuOpen: false

    signal toggleControlCenter()
    signal toggleNotifications()
    signal togglePowerMenu()
    signal tooltipHoverChanged(Item target, string text, bool isHovered)
    signal trayMenuRequested(Item target, var menuHandle, string title)

    property bool trayExpanded: false

    spacing: compact ? 2 : 4

    readonly property var device: Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wired)
                               ?? Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wifi)
    readonly property bool wireless: device?.type === DeviceType.Wifi
    readonly property string wifiName: wireless ? (device.networks.values.find(n => n.connected)?.name ?? "Wi-Fi") : ""
    readonly property string networkTooltip: wireless ? ("Wi-Fi: " + wifiName) : device ? ("Ethernet: " + device.name) : "Network disconnected"
    readonly property var trayItems: SystemTray.items.values
    readonly property bool trayCollapsible: trayItems.length > 3

    // System Tray (compact strip, collapsible when > 3 icons)
    Column {
        visible: column.trayItems.length > 0
        width: column.width
        spacing: 2

        BarGlyphButton {
            visible: column.trayCollapsible
            glyph: column.trayExpanded ? "" : ""
            glyphSize: 12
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
                width: column.width
                height: 26

                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: Theme.radiusSm
                    color: trayHover.hovered ? Qt.alpha(Theme.fg0, 0.11) : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                }

                Image {
                    anchors.centerIn: parent
                    width: 15
                    height: 15
                    sourceSize: Qt.size(16, 16)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    source: trayDelegate.modelData.icon || ""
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

        Item {
            width: parent.width
            height: 6
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 1
                color: Theme.glassSubtleBorder
            }
        }
    }

    // Active Media indicator (only shown when an MPRIS player is active)
    BarGlyphButton {
        visible: Media.hasPlayer
        glyph: Media.isPlaying ? "󰎈" : "󰏤"
        glyphSize: 14
        active: Media.isPlaying
        dimmed: !Media.isPlaying
        accessibleName: Media.isPlaying ? "Pause media" : "Play media"
        tooltipText: (Media.title || "Media") + (Media.artist ? " — " + Media.artist : "")
        onActivated: Media.togglePlaying()
        onSecondaryActivated: column.toggleControlCenter()
        onScrolled: dir => dir > 0 ? Media.previous() : Media.next()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // Keyboard layout switcher (shown when multiple layouts are configured, e.g. US / RS)
    BarGlyphButton {
        visible: Niri.hasMultipleLayouts
        label: Niri.keyboardLayoutShort
        glyphColor: Theme.secondary
        accessibleName: "Keyboard layout " + Niri.keyboardLayoutName
        tooltipText: "Layout: " + Niri.keyboardLayoutName
        onActivated: Niri.switchKeyboardLayout()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // Network (opens Control Center)
    BarGlyphButton {
        glyph: column.wireless ? "" : column.device ? "󰈀" : "󰖪"
        active: column.controlCenterOpen
        dimmed: !column.device
        accessibleName: column.networkTooltip
        tooltipText: column.networkTooltip + " · Control Center"
        onActivated: column.toggleControlCenter()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // Microphone (left: mute, right: Control Center, scroll: gain)
    BarGlyphButton {
        enabled: Audio.sourceReady
        glyph: Audio.micGlyph
        dimmed: !Audio.sourceReady || Audio.micMuted
        checkable: true
        checked: Audio.micMuted
        accessibleName: "Mute microphone"
        tooltipText: Audio.micMuted ? "Microphone muted" : ("Microphone: " + Audio.micVolumePercent + "%")
        onActivated: Audio.toggleMicMute()
        onSecondaryActivated: column.toggleControlCenter()
        onScrolled: dir => Audio.adjustMicVolume(dir * 0.05)
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // Audio Output (left: mute, right: Control Center, scroll: volume)
    BarGlyphButton {
        enabled: Audio.sinkReady
        glyph: Audio.volumeGlyph
        dimmed: !Audio.sinkReady || Audio.muted
        checkable: true
        checked: Audio.muted
        accessibleName: "Mute sound"
        tooltipText: Audio.muted ? "Volume muted" : ("Volume: " + Audio.volumePercent + "%")
        onActivated: Audio.toggleMute()
        onSecondaryActivated: column.toggleControlCenter()
        onScrolled: dir => Audio.adjustVolume(dir * 0.05)
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    // Notifications (left: toggle center, right/middle: toggle Do Not Disturb)
    BarGlyphButton {
        glyph: Notifications.dnd ? "󰂛" : Notifications.count > 0 ? "󰂚" : "󰂜"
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

    // Power menu trigger
    BarGlyphButton {
        glyph: "󰐥"
        glyphSize: 14
        active: column.powerMenuOpen
        glyphColor: column.powerMenuOpen ? Theme.danger : Theme.secondary
        accessibleName: "Power menu"
        tooltipText: "Power menu (Mod+X)"
        onActivated: column.togglePowerMenu()
        onTooltipHoverChanged: (t, txt, h) => column.tooltipHoverChanged(t, txt, h)
    }

    Item {
        width: parent.width
        height: 8
        Rectangle {
            anchors.centerIn: parent
            width: 14
            height: 1
            color: Theme.glassSubtleBorder
        }
    }

    // Clock (click opens Control Center, hover shows full date)
    Item {
        id: clockBox
        width: column.width
        height: clockCol.implicitHeight + 6

        Rectangle {
            anchors.centerIn: parent
            width: 28
            height: parent.height
            radius: Theme.radiusSm
            color: clockHover.hovered ? Qt.alpha(Theme.fg0, 0.09) : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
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
                font.weight: Font.DemiBold
                text: Clock.hours
            }
            BarText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12
                font.weight: Font.DemiBold
                text: Clock.minutes
            }
            BarText {
                visible: !column.compact
                width: parent.width
                topPadding: 3
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 10
                font.weight: Font.Medium
                color: Theme.secondary
                text: Clock.weekdayShort
            }
            BarText {
                visible: !column.compact
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 10
                font.weight: Font.Medium
                color: Theme.secondary
                text: Clock.dayNumber
            }
        }

        HoverHandler {
            id: clockHover
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: column.tooltipHoverChanged(clockBox, Clock.fullDate, hovered)
        }
        TapHandler {
            onTapped: column.toggleControlCenter()
        }
    }
}
