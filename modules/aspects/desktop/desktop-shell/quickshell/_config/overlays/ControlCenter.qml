import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Wayland
import "../services"
import "../components"

PanelWindow {
    id: panel

    property bool open: false

    signal lockRequested()
    signal powerMenuRequested()

    function openOn(output) {
        if (output) screen = output
        ccFlick.contentY = 0
        Brightness.refresh()
        open = true
    }

    function close() {
        open = false
    }

    onOpenChanged: {
        Media.pollPosition = open
    }

    readonly property var netDevice: Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wired)
                                  ?? Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wifi)
                                  ?? Networking.devices.values.find(d => d.type === DeviceType.Wifi)
                                  ?? null
    readonly property bool isWireless: netDevice?.type === DeviceType.Wifi
    readonly property string netTitle: isWireless ? "Wi-Fi" : netDevice ? "Ethernet" : "Network"
    readonly property string netSubtitle: {
        if (isWireless && netDevice.connected) {
            return netDevice.networks.values.find(n => n.connected)?.name ?? "Connected"
        }
        if (netDevice && netDevice.connected) return netDevice.name || "Connected"
        if (isWireless && !Networking.wifiEnabled) return "Off"
        return "Disconnected"
    }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-control-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: sheet; radius: sheet.radius }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: panel.open
        onActivated: panel.close()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!sheet.contains(mapToItem(sheet, mouse.x, mouse.y))) panel.close()
        }
    }

    Item {
        id: container
        x: Theme.barOuterWidth + Theme.barMargin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barMargin
        width: Math.min(344, Math.max(280, panel.width - Theme.barOuterWidth - Theme.barMargin * 2))
        height: sheet.height

        RectangularShadow {
            anchors.fill: sheet
            radius: sheet.radius
            blur: 26
            offset.y: 8
            color: Theme.shadowColor
        }

        PanelSurface {
            id: sheet
            readonly property real maxSheetHeight: Math.max(240, panel.height - Theme.barMargin * 2)
            width: parent.width
            height: Math.min(contentCol.implicitHeight + 28, maxSheetHeight)
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }

            Flickable {
                id: ccFlick
                readonly property bool hasScrollbar: contentHeight > height + 1
                anchors { fill: parent; margins: 14 }
                contentWidth: width
                contentHeight: contentCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    id: ccScroll
                    policy: ccFlick.hasScrollbar ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    width: 4
                    padding: 0
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: ccScroll.pressed ? Theme.accent
                             : ccScroll.hovered ? Qt.alpha(Theme.fg0, 0.42)
                             : Qt.alpha(Theme.fg0, 0.22)
                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                    }
                    background: Item {}
                }

                ColumnLayout {
                    id: contentCol
                    width: ccFlick.width - (ccFlick.hasScrollbar ? 8 : 0)
                    spacing: 10

                // Quick tiles row: Network + Do Not Disturb
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Network quick tile
                    Rectangle {
                        id: netTile
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 58
                        radius: Theme.radiusMd
                        readonly property bool active: !!panel.netDevice?.connected
                        color: (panel.isWireless && netHover.hovered)
                            ? Qt.alpha(active ? Theme.accent : Theme.fg0, active ? 0.24 : 0.14)
                            : Qt.alpha(active ? Theme.accent : Theme.surface, active ? 0.16 : 0.55)
                        border.width: 1
                        border.color: active ? Qt.alpha(Theme.accent, 0.38) : Theme.glassSubtleBorder

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        HoverHandler {
                            id: netHover
                            cursorShape: panel.isWireless ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }
                        TapHandler {
                            onTapped: {
                                if (panel.isWireless) Networking.wifiEnabled = !Networking.wifiEnabled
                            }
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10

                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: 16
                                color: netTile.active ? Qt.alpha(Theme.accent, 0.24) : Qt.alpha(Theme.fg0, 0.08)

                                SymbolIcon {
                                    anchors.centerIn: parent
                                    size: 17
                                    filled: netTile.active
                                    color: netTile.active ? Theme.accent : Theme.muted
                                    name: panel.isWireless ? "wifi" : panel.netDevice ? "lan" : "wifi_off"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 1

                                BarText {
                                    Layout.fillWidth: true
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    text: panel.netTitle
                                }
                                BarText {
                                    Layout.fillWidth: true
                                    font.pixelSize: 11
                                    font.weight: Font.Normal
                                    color: Theme.secondary
                                    text: panel.netSubtitle
                                }
                            }
                        }
                    }

                    // Do Not Disturb quick tile
                    Rectangle {
                        id: dndTile
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 58
                        radius: Theme.radiusMd
                        readonly property bool active: Notifications.dnd
                        color: dndHover.hovered
                            ? Qt.alpha(active ? Theme.magenta : Theme.fg0, active ? 0.26 : 0.14)
                            : Qt.alpha(active ? Theme.magenta : Theme.surface, active ? 0.18 : 0.55)
                        border.width: 1
                        border.color: active ? Qt.alpha(Theme.magenta, 0.42) : Theme.glassSubtleBorder

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        HoverHandler { id: dndHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Notifications.toggleDnd() }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10

                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: 16
                                color: dndTile.active ? Qt.alpha(Theme.magenta, 0.25) : Qt.alpha(Theme.fg0, 0.08)

                                SymbolIcon {
                                    anchors.centerIn: parent
                                    size: 17
                                    filled: dndTile.active
                                    color: dndTile.active ? Theme.magenta : Theme.secondary
                                    name: Notifications.dnd ? "notifications_off" : "notifications"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 1

                                BarText {
                                    Layout.fillWidth: true
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    text: "Focus"
                                }
                                BarText {
                                    Layout.fillWidth: true
                                    font.pixelSize: 11
                                    font.weight: Font.Normal
                                    color: Theme.secondary
                                    text: Notifications.dnd ? "Do Not Disturb" : "Alerts On"
                                }
                            }
                        }
                    }
                }

                // Peripheral Batteries card (wireless mouse, keyboard, controllers, headsets)
                Rectangle {
                    visible: Battery.hasPeripherals
                    Layout.fillWidth: true
                    implicitHeight: batteryCol.implicitHeight + 20
                    radius: Theme.radiusMd
                    color: Qt.alpha(Theme.surface, 0.52)
                    border.width: 1
                    border.color: Theme.glassSubtleBorder

                    ColumnLayout {
                        id: batteryCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 8

                        Repeater {
                            model: Battery.peripherals
                            delegate: ColumnLayout {
                                id: devRow
                                required property var modelData
                                readonly property int pct: Battery.percent(modelData)
                                readonly property bool charging: Battery.isCharging(modelData)
                                readonly property bool critical: Battery.isCritical(modelData)
                                readonly property bool low: Battery.isLow(modelData)
                                readonly property color tone: charging ? Theme.success
                                    : critical ? Theme.danger
                                    : low ? Theme.warning
                                    : Theme.accent

                                Layout.fillWidth: true
                                spacing: 5

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: 12
                                        color: Qt.alpha(devRow.tone, 0.18)
                                        border.width: 1
                                        border.color: Qt.alpha(devRow.tone, 0.40)

                                        SymbolIcon {
                                            anchors.centerIn: parent
                                            size: 14
                                            filled: true
                                            color: devRow.tone
                                            name: Battery.deviceSymbol(devRow.modelData)
                                        }
                                    }

                                    BarText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        text: Battery.label(devRow.modelData)
                                    }

                                    SymbolIcon {
                                        visible: devRow.charging
                                        size: 14
                                        color: Theme.success
                                        name: "bolt"
                                    }

                                    BarText {
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: (devRow.critical || devRow.low || devRow.charging) ? devRow.tone : Theme.secondary
                                        text: devRow.pct + "%"
                                    }
                                }

                                GlassSlider {
                                    Layout.fillWidth: true
                                    interactive: false
                                    trackHeight: 4
                                    value: devRow.pct / 100
                                    fillColor: devRow.tone
                                }
                            }
                        }
                    }
                }

                // Display Brightness card (DDC/CI via raito)
                Rectangle {
                    visible: Brightness.available
                    Layout.fillWidth: true
                    implicitHeight: brightCol.implicitHeight + 20
                    radius: Theme.radiusMd
                    color: Qt.alpha(Theme.surface, 0.52)
                    border.width: 1
                    border.color: Theme.glassSubtleBorder

                    ColumnLayout {
                        id: brightCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 12
                                color: Qt.alpha(Theme.accent, 0.20)
                                border.width: 1
                                border.color: Qt.alpha(Theme.accent, 0.45)

                                SymbolIcon {
                                    anchors.centerIn: parent
                                    size: 15
                                    filled: true
                                    color: Theme.accent
                                    name: Brightness.symbol
                                }
                            }

                            BarText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                text: Brightness.displayModel || "Display"
                            }

                            BarText {
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.secondary
                                text: Brightness.level + "%"
                            }
                        }

                        GlassSlider {
                            Layout.fillWidth: true
                            value: Brightness.fraction
                            wheelStep: 0.05
                            onMoved: v => Brightness.setLevel(v * 100, false)
                        }
                    }
                }

                // Media Player card (MPRIS: Spotify, mpv, browsers)
                Rectangle {
                    visible: Media.hasPlayer
                    Layout.fillWidth: true
                    implicitHeight: mediaCol.implicitHeight + 20
                    radius: Theme.radiusMd
                    color: Qt.alpha(Theme.surface, 0.52)
                    border.width: 1
                    border.color: Theme.glassSubtleBorder

                    ColumnLayout {
                        id: mediaCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                implicitWidth: 44
                                implicitHeight: 44
                                radius: Theme.radiusSm
                                color: Qt.alpha(Theme.accent, 0.16)

                                RoundedImage {
                                    id: albumArt
                                    anchors.fill: parent
                                    radius: Theme.radiusSm
                                    source: Media.artUrl
                                }

                                SymbolIcon {
                                    anchors.centerIn: parent
                                    visible: albumArt.status !== Image.Ready
                                    size: 20
                                    filled: true
                                    color: Theme.accent
                                    name: "music_note"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 2

                                BarText {
                                    Layout.fillWidth: true
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    text: Media.title || "Playing"
                                }
                                BarText {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    font.pixelSize: 11
                                    font.weight: Font.Normal
                                    color: Theme.secondary
                                    text: Media.artist || Media.identity
                                }
                            }

                            Row {
                                spacing: 4
                                GlassButton {
                                    compact: true
                                    pillHeight: 26
                                    enabled: Media.canPrev
                                    symbol: "skip_previous"
                                    symbolFilled: true
                                    accessibleName: "Previous track"
                                    onActivated: Media.previous()
                                }
                                GlassButton {
                                    compact: true
                                    pillHeight: 26
                                    active: Media.isPlaying
                                    enabled: Media.canToggle
                                    symbol: Media.isPlaying ? "pause" : "play_arrow"
                                    symbolFilled: true
                                    accessibleName: Media.isPlaying ? "Pause" : "Play"
                                    onActivated: Media.togglePlaying()
                                }
                                GlassButton {
                                    compact: true
                                    pillHeight: 26
                                    enabled: Media.canNext
                                    symbol: "skip_next"
                                    symbolFilled: true
                                    accessibleName: "Next track"
                                    onActivated: Media.next()
                                }
                            }
                        }

                        RowLayout {
                            visible: Media.canSeek
                            Layout.fillWidth: true
                            spacing: 8

                            BarText {
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.muted
                                text: Media.formatTime(Media.position)
                            }
                            GlassSlider {
                                Layout.fillWidth: true
                                trackHeight: 4
                                value: Media.length > 0 ? Media.position / Media.length : 0
                                onMoved: v => Media.seekTo(v * Media.length)
                            }
                            BarText {
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.muted
                                text: Media.formatTime(Media.length)
                            }
                        }
                    }
                }

                // Minimal footer: date + lock & power shortcuts
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    spacing: 6

                    BarText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.secondary
                        text: Clock.fullDate
                    }

                    GlassButton {
                        compact: true
                        pillHeight: 26
                        symbol: "lock"
                        accessibleName: "Lock session"
                        onActivated: {
                            panel.close()
                            panel.lockRequested()
                        }
                    }

                    GlassButton {
                        compact: true
                        pillHeight: 26
                        danger: true
                        symbol: "power_settings_new"
                        accessibleName: "Open power menu"
                        onActivated: {
                            panel.close()
                            panel.powerMenuRequested()
                        }
                    }
                }
                }
            }
        }
    }
}
