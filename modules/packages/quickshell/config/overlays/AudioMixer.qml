import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

PanelWindow {
    id: panel

    property bool open: false
    property bool sinksExpanded: false
    property bool sourcesExpanded: false
    property var brokenIcons: ({})

    function markBrokenIcon(iconName) {
        if (!iconName || brokenIcons[iconName]) return
        brokenIcons = Object.assign({}, brokenIcons, { [iconName]: true })
    }

    function openOn(output) {
        if (output) screen = output
        sinksExpanded = false
        sourcesExpanded = false
        mixerFlick.contentY = 0
        open = true
    }

    function close() {
        open = false
    }

    onOpenChanged: {
        if (!open) {
            sinksExpanded = false
            sourcesExpanded = false
        }
    }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-audio-mixer"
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
        width: Math.min(352, Math.max(288, panel.width - Theme.barOuterWidth - Theme.barMargin * 2))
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
            height: Math.min(headerRow.height + contentCol.implicitHeight + 38, maxSheetHeight)
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }

            // Header bar
            RowLayout {
                id: headerRow
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
                height: 26
                spacing: 8

                BarText {
                    Layout.fillWidth: true
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    text: "Audio Mixer"
                }

                GlassButton {
                    compact: true
                    pillHeight: 24
                    symbol: "close"
                    accessibleName: "Close audio mixer"
                    onActivated: panel.close()
                }
            }

            Flickable {
                id: mixerFlick
                readonly property bool hasScrollbar: contentHeight > height + 1
                anchors {
                    top: headerRow.bottom
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                    topMargin: 10
                    bottomMargin: 14
                    leftMargin: 14
                    rightMargin: 14
                }
                contentWidth: width
                contentHeight: contentCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    id: mixerScroll
                    policy: mixerFlick.hasScrollbar ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    width: 4
                    padding: 0
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: mixerScroll.pressed ? Theme.accent
                             : mixerScroll.hovered ? Qt.alpha(Theme.fg0, 0.42)
                             : Qt.alpha(Theme.fg0, 0.22)
                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                    }
                    background: Item {}
                }

                ColumnLayout {
                    id: contentCol
                    width: mixerFlick.width - (mixerFlick.hasScrollbar ? 8 : 0)
                    spacing: 10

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
                                    symbol: Audio.volumeSymbol
                                    symbolFilled: !Audio.muted && Audio.sinkReady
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

                                    HoverHandler {
                                        cursorShape: Audio.sinks.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    }
                                    TapHandler {
                                        onTapped: {
                                            if (Audio.sinks.length > 1) {
                                                panel.sinksExpanded = !panel.sinksExpanded
                                                if (panel.sinksExpanded) panel.sourcesExpanded = false
                                            }
                                        }
                                    }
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
                                    symbol: panel.sinksExpanded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                                    accessibleName: "Switch audio output"
                                    onActivated: {
                                        panel.sinksExpanded = !panel.sinksExpanded
                                        if (panel.sinksExpanded) panel.sourcesExpanded = false
                                    }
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
                                            SymbolIcon {
                                                size: 14
                                                color: sinkRow.isCurrent ? Theme.accent : "transparent"
                                                name: "check"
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
                                    symbol: Audio.micSymbol
                                    symbolFilled: !Audio.micMuted && Audio.sourceReady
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

                                    HoverHandler {
                                        cursorShape: Audio.sources.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    }
                                    TapHandler {
                                        onTapped: {
                                            if (Audio.sources.length > 1) {
                                                panel.sourcesExpanded = !panel.sourcesExpanded
                                                if (panel.sourcesExpanded) panel.sinksExpanded = false
                                            }
                                        }
                                    }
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
                                    symbol: panel.sourcesExpanded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                                    accessibleName: "Switch microphone input"
                                    onActivated: {
                                        panel.sourcesExpanded = !panel.sourcesExpanded
                                        if (panel.sourcesExpanded) panel.sinksExpanded = false
                                    }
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
                                            SymbolIcon {
                                                size: 14
                                                color: srcRow.isCurrent ? Theme.accent : "transparent"
                                                name: "check"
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

                    // Per-Application PipeWire Streams card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: appsCol.implicitHeight + 20
                        radius: Theme.radiusMd
                        color: Qt.alpha(Theme.surface, 0.52)
                        border.width: 1
                        border.color: Theme.glassSubtleBorder

                        ColumnLayout {
                            id: appsCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                BarText {
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: Theme.secondary
                                    text: "Applications"
                                }

                                Rectangle {
                                    visible: Audio.playbackStreams.length > 0
                                    implicitWidth: Math.max(18, appCountText.implicitWidth + 8)
                                    implicitHeight: 16
                                    radius: 8
                                    color: Qt.alpha(Theme.accent, 0.20)
                                    BarText {
                                        id: appCountText
                                        anchors.centerIn: parent
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                        text: String(Audio.playbackStreams.length)
                                    }
                                }

                                Item { Layout.fillWidth: true }
                            }

                            BarText {
                                visible: Audio.playbackStreams.length === 0
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                Layout.bottomMargin: 4
                                horizontalAlignment: Text.AlignHCenter
                                font.pixelSize: 11
                                font.weight: Font.Normal
                                color: Theme.muted
                                text: "No active audio streams"
                            }

                            Repeater {
                                model: Audio.playbackStreams
                                delegate: ColumnLayout {
                                    id: streamItem
                                    required property var modelData
                                    readonly property bool ready: !!modelData?.ready && !!modelData?.audio
                                    readonly property real vol: ready ? Math.max(0, modelData.audio.volume) : 0
                                    readonly property int pct: Math.round(vol * 100)
                                    readonly property bool isMuted: ready ? modelData.audio.muted : true
                                    readonly property string appName: Audio.streamLabel(modelData)
                                    readonly property string subLabel: Audio.streamSubtitle(modelData)
                                    readonly property string iconName: Audio.streamIcon(modelData)

                                    Layout.fillWidth: true
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            implicitWidth: 24
                                            implicitHeight: 24
                                            radius: 6
                                            color: Qt.alpha(Theme.fg0, 0.07)
                                            border.width: 1
                                            border.color: Qt.alpha(Theme.fg0, 0.08)

                                            Image {
                                                id: streamIconImg
                                                anchors.centerIn: parent
                                                width: 16
                                                height: 16
                                                asynchronous: true
                                                smooth: true
                                                mipmap: true
                                                readonly property int dprSize: Math.max(32, Math.ceil(width * (Screen.devicePixelRatio || 1)))
                                                sourceSize: Qt.size(dprSize, dprSize)
                                                fillMode: Image.PreserveAspectFit
                                                source: {
                                                    if (!streamItem.iconName || panel.brokenIcons[streamItem.iconName]) return ""
                                                    return streamItem.iconName.startsWith("/")
                                                        ? "file://" + streamItem.iconName
                                                        : Quickshell.iconPath(streamItem.iconName, true)
                                                }
                                                onStatusChanged: {
                                                    if (status === Image.Error && streamItem.iconName) {
                                                        panel.markBrokenIcon(streamItem.iconName)
                                                    }
                                                }
                                            }

                                            SymbolIcon {
                                                anchors.centerIn: parent
                                                visible: streamIconImg.status !== Image.Ready
                                                size: 14
                                                color: streamItem.isMuted ? Theme.muted : Theme.accent
                                                name: "graphic_eq"
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: 0

                                            BarText {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: streamItem.isMuted ? Theme.muted : Theme.foreground
                                                text: streamItem.appName
                                            }

                                            BarText {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                visible: streamItem.subLabel.length > 0
                                                font.pixelSize: 10
                                                font.weight: Font.Normal
                                                color: Theme.muted
                                                text: streamItem.subLabel
                                            }
                                        }

                                        BarText {
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: streamItem.isMuted ? Theme.muted : Theme.secondary
                                            text: streamItem.isMuted ? "Muted" : streamItem.pct + "%"
                                        }

                                        GlassButton {
                                            compact: true
                                            pillHeight: 22
                                            active: !streamItem.isMuted && streamItem.ready
                                            symbol: streamItem.isMuted ? "volume_off" : "volume_up"
                                            symbolFilled: !streamItem.isMuted
                                            accessibleName: "Toggle mute for " + streamItem.appName
                                            onActivated: Audio.toggleNodeMute(streamItem.modelData)
                                        }
                                    }

                                    GlassSlider {
                                        Layout.fillWidth: true
                                        trackHeight: 4
                                        value: streamItem.vol
                                        muted: streamItem.isMuted
                                        interactive: streamItem.ready
                                        onMoved: v => Audio.setNodeVolume(streamItem.modelData, v)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
