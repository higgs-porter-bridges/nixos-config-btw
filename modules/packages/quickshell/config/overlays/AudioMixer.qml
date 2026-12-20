import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../services"
import "../components"

DrawerOverlay {
    id: panel

    namespace: "quickshell-audio-mixer"
    preferredWidth: 352
    minWidth: 288
    contentHeight: headerRow.height + contentCol.implicitHeight + 38

    property bool sinksExpanded: false
    property bool sourcesExpanded: false
    property var brokenIcons: ({})

    function markBrokenIcon(iconName) {
        if (!iconName || brokenIcons[iconName]) return
        brokenIcons = Object.assign({}, brokenIcons, { [iconName]: true })
    }

    onAboutToOpen: {
        sinksExpanded = false
        sourcesExpanded = false
        mixerFlick.contentY = 0
    }

    onOpenChanged: {
        if (!open) {
            sinksExpanded = false
            sourcesExpanded = false
        }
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

        ScrollBar.vertical: GlassScrollBar {
            needed: mixerFlick.hasScrollbar
        }

        ColumnLayout {
            id: contentCol
            width: mixerFlick.width - (mixerFlick.hasScrollbar ? 8 : 0)
            spacing: 10

            // Sound Output card
            AudioDeviceCard {
                Layout.fillWidth: true
                device: Audio.sink
                devices: Audio.sinks
                ready: Audio.sinkReady
                volume: Audio.volume
                volumePercent: Audio.volumePercent
                muted: Audio.muted
                iconSymbol: Audio.volumeSymbol
                expanded: panel.sinksExpanded
                muteAccessibleName: "Toggle output mute"
                switchAccessibleName: "Switch audio output"
                onToggleMute: Audio.toggleMute()
                onVolumeMoved: v => Audio.setVolume(v)
                onToggleExpanded: {
                    panel.sinksExpanded = !panel.sinksExpanded
                    if (panel.sinksExpanded) panel.sourcesExpanded = false
                }
                onDeviceSelected: node => {
                    Audio.setDefaultSink(node)
                    panel.sinksExpanded = false
                }
            }

            // Microphone Input card
            AudioDeviceCard {
                visible: Audio.sourceReady
                Layout.fillWidth: true
                device: Audio.source
                devices: Audio.sources
                ready: Audio.sourceReady
                volume: Audio.micVolume
                volumePercent: Audio.micVolumePercent
                muted: Audio.micMuted
                iconSymbol: Audio.micSymbol
                expanded: panel.sourcesExpanded
                muteAccessibleName: "Toggle microphone mute"
                switchAccessibleName: "Switch microphone input"
                onToggleMute: Audio.toggleMicMute()
                onVolumeMoved: v => Audio.setMicVolume(v)
                onToggleExpanded: {
                    panel.sourcesExpanded = !panel.sourcesExpanded
                    if (panel.sourcesExpanded) panel.sinksExpanded = false
                }
                onDeviceSelected: node => {
                    Audio.setDefaultSource(node)
                    panel.sourcesExpanded = false
                }
            }

            // Per-Application PipeWire Streams card
            GlassCard {
                Layout.fillWidth: true
                implicitHeight: appsCol.implicitHeight + 20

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
