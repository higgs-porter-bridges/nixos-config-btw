import QtQuick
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
    property bool sinksExpanded: false
    property bool sourcesExpanded: false

    signal lockRequested()
    signal powerMenuRequested()

    property real animProgress: open ? 1 : 0
    Behavior on animProgress {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    function openOn(output) {
        if (output) screen = output
        sinksExpanded = false
        sourcesExpanded = false
        Brightness.refresh()
        open = true
    }

    function close() {
        open = false
    }

    onOpenChanged: {
        Media.pollPosition = open
        if (!open) {
            sinksExpanded = false
            sourcesExpanded = false
        }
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

    visible: open || animProgress > 0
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
        x: Theme.barWidth + 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: Math.min(344, Math.max(280, panel.width - Theme.barWidth - 28))
        height: sheet.height
        opacity: panel.animProgress

        RectangularShadow {
            anchors.fill: sheet
            radius: sheet.radius
            blur: 26
            offset.y: 8
            color: Theme.shadowColor
        }

        PanelSurface {
            id: sheet
            width: parent.width
            height: contentCol.implicitHeight + 28
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: contentCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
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
                        color: netHover.hovered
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

                                BarText {
                                    anchors.centerIn: parent
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    font.weight: Font.Normal
                                    color: netTile.active ? Theme.accent : Theme.muted
                                    text: panel.isWireless ? "" : panel.netDevice ? "󰈀" : "󰖪"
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

                                BarText {
                                    anchors.centerIn: parent
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    font.weight: Font.Normal
                                    color: dndTile.active ? Theme.magenta : Theme.secondary
                                    text: Notifications.dnd ? "󰂛" : "󰂚"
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

                // Sound Output card (slider + collapsible device switcher)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: outputCol.implicitHeight + 20
                    radius: Theme.radiusMd
                    color: Qt.alpha(Theme.surface, 0.52)
                    border.width: 1
                    border.color: Theme.glassSubtleBorder

                    ColumnLayout {
                        id: outputCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            GlassButton {
                                compact: true
                                pillHeight: 24
                                glyph: Audio.volumeGlyph
                                active: !Audio.muted && Audio.sinkReady
                                accessibleName: "Toggle output mute"
                                onActivated: Audio.toggleMute()
                            }

                            BarText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                text: Audio.nodeLabel(Audio.sink)
                            }

                            BarText {
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Audio.muted ? Theme.muted : Theme.secondary
                                text: Audio.muted ? "Muted" : Audio.volumePercent + "%"
                            }

                            GlassButton {
                                visible: Audio.sinks.length > 1
                                compact: true
                                pillHeight: 22
                                glyph: panel.sinksExpanded ? "" : ""
                                accessibleName: "Switch audio output"
                                onActivated: panel.sinksExpanded = !panel.sinksExpanded
                            }
                        }

                        GlassSlider {
                            Layout.fillWidth: true
                            value: Audio.volume
                            muted: Audio.muted
                            interactive: Audio.sinkReady
                            onMoved: v => Audio.setVolume(v)
                        }

                        ColumnLayout {
                            visible: panel.sinksExpanded && Audio.sinks.length > 1
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: 2

                            Repeater {
                                model: Audio.sinks
                                delegate: Rectangle {
                                    id: sinkRow
                                    required property var modelData
                                    readonly property bool isCurrent: Audio.sink && modelData.id === Audio.sink.id
                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    radius: Theme.radiusSm
                                    color: isCurrent ? Qt.alpha(Theme.accent, 0.18)
                                         : sinkHover.hovered ? Qt.alpha(Theme.fg0, 0.10) : "transparent"

                                    HoverHandler { id: sinkHover; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        onTapped: {
                                            Audio.setDefaultSink(sinkRow.modelData)
                                            panel.sinksExpanded = false
                                        }
                                    }

                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                        spacing: 8
                                        BarText {
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: sinkRow.isCurrent ? Theme.accent : "transparent"
                                            text: ""
                                        }
                                        BarText {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            font.pixelSize: 11
                                            font.weight: sinkRow.isCurrent ? Font.DemiBold : Font.Normal
                                            color: sinkRow.isCurrent ? Theme.foreground : Theme.secondary
                                            text: Audio.nodeLabel(sinkRow.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Microphone Input card
                Rectangle {
                    visible: Audio.sourceReady
                    Layout.fillWidth: true
                    implicitHeight: inputCol.implicitHeight + 20
                    radius: Theme.radiusMd
                    color: Qt.alpha(Theme.surface, 0.52)
                    border.width: 1
                    border.color: Theme.glassSubtleBorder

                    ColumnLayout {
                        id: inputCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            GlassButton {
                                compact: true
                                pillHeight: 24
                                glyph: Audio.micGlyph
                                active: !Audio.micMuted && Audio.sourceReady
                                accessibleName: "Toggle microphone mute"
                                onActivated: Audio.toggleMicMute()
                            }

                            BarText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                text: Audio.nodeLabel(Audio.source)
                            }

                            BarText {
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Audio.micMuted ? Theme.muted : Theme.secondary
                                text: Audio.micMuted ? "Muted" : Audio.micVolumePercent + "%"
                            }

                            GlassButton {
                                visible: Audio.sources.length > 1
                                compact: true
                                pillHeight: 22
                                glyph: panel.sourcesExpanded ? "" : ""
                                accessibleName: "Switch microphone input"
                                onActivated: panel.sourcesExpanded = !panel.sourcesExpanded
                            }
                        }

                        GlassSlider {
                            Layout.fillWidth: true
                            value: Audio.micVolume
                            muted: Audio.micMuted
                            interactive: Audio.sourceReady
                            onMoved: v => Audio.setMicVolume(v)
                        }

                        ColumnLayout {
                            visible: panel.sourcesExpanded && Audio.sources.length > 1
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: 2

                            Repeater {
                                model: Audio.sources
                                delegate: Rectangle {
                                    id: srcRow
                                    required property var modelData
                                    readonly property bool isCurrent: Audio.source && modelData.id === Audio.source.id
                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    radius: Theme.radiusSm
                                    color: isCurrent ? Qt.alpha(Theme.accent, 0.18)
                                         : srcHover.hovered ? Qt.alpha(Theme.fg0, 0.10) : "transparent"

                                    HoverHandler { id: srcHover; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        onTapped: {
                                            Audio.setDefaultSource(srcRow.modelData)
                                            panel.sourcesExpanded = false
                                        }
                                    }

                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                        spacing: 8
                                        BarText {
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: srcRow.isCurrent ? Theme.accent : "transparent"
                                            text: ""
                                        }
                                        BarText {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            font.pixelSize: 11
                                            font.weight: srcRow.isCurrent ? Font.DemiBold : Font.Normal
                                            color: srcRow.isCurrent ? Theme.foreground : Theme.secondary
                                            text: Audio.nodeLabel(srcRow.modelData)
                                        }
                                    }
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

                                BarText {
                                    anchors.centerIn: parent
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    font.weight: Font.Normal
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideNone
                                    color: Theme.accent
                                    text: Brightness.glyph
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
                                clip: true

                                Image {
                                    id: albumArt
                                    anchors.fill: parent
                                    sourceSize: Qt.size(88, 88)
                                    fillMode: Image.PreserveAspectCrop
                                    source: Media.artUrl
                                }

                                BarText {
                                    anchors.centerIn: parent
                                    visible: albumArt.status !== Image.Ready
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    font.weight: Font.Normal
                                    color: Theme.accent
                                    text: "󰎈"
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
                                    glyph: "󰒮"
                                    accessibleName: "Previous track"
                                    onActivated: Media.previous()
                                }
                                GlassButton {
                                    compact: true
                                    pillHeight: 26
                                    active: Media.isPlaying
                                    enabled: Media.canToggle
                                    glyph: Media.isPlaying ? "󰏤" : "󰐊"
                                    accessibleName: Media.isPlaying ? "Pause" : "Play"
                                    onActivated: Media.togglePlaying()
                                }
                                GlassButton {
                                    compact: true
                                    pillHeight: 26
                                    enabled: Media.canNext
                                    glyph: "󰒭"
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
                        glyph: "󰌾"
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
                        glyph: "󰐥"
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
