import QtQuick
import QtQuick.Layouts
import "../services"

GlassCard {
    id: card

    required property var device
    required property var devices
    required property bool ready
    required property real volume
    required property int volumePercent
    required property bool muted
    required property string iconSymbol
    property bool expanded: false
    property string muteAccessibleName: "Toggle mute"
    property string switchAccessibleName: "Switch audio device"

    signal toggleMute()
    signal volumeMoved(real newValue)
    signal deviceSelected(var node)
    signal toggleExpanded()

    implicitHeight: bodyCol.implicitHeight + 20

    ColumnLayout {
        id: bodyCol
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            GlassButton {
                compact: true
                pillHeight: 24
                symbol: card.iconSymbol
                symbolFilled: !card.muted && card.ready
                active: !card.muted && card.ready
                accessibleName: card.muteAccessibleName
                onActivated: card.toggleMute()
            }

            BarText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                font.pixelSize: 12
                font.weight: Font.DemiBold
                text: Audio.nodeLabel(card.device)

                HoverHandler {
                    cursorShape: card.devices.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
                TapHandler {
                    onTapped: {
                        if (card.devices.length > 1) card.toggleExpanded()
                    }
                }
            }

            BarText {
                font.pixelSize: 11
                font.weight: Font.Medium
                color: card.muted ? Theme.muted : Theme.secondary
                text: card.muted ? "Muted" : card.volumePercent + "%"
            }

            GlassButton {
                visible: card.devices.length > 1
                compact: true
                pillHeight: 22
                symbol: card.expanded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                accessibleName: card.switchAccessibleName
                onActivated: card.toggleExpanded()
            }
        }

        GlassSlider {
            Layout.fillWidth: true
            value: card.volume
            muted: card.muted
            interactive: card.ready
            onMoved: v => card.volumeMoved(v)
        }

        ColumnLayout {
            visible: card.expanded && card.devices.length > 1
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 2

            Repeater {
                model: card.devices
                delegate: Rectangle {
                    id: devRow
                    required property var modelData
                    readonly property bool isCurrent: !!card.device && modelData.id === card.device.id
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: Theme.radiusSm
                    color: isCurrent ? Qt.alpha(Theme.accent, 0.18)
                         : rowHover.hovered ? Qt.alpha(Theme.fg0, 0.10) : "transparent"

                    HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: card.deviceSelected(devRow.modelData)
                    }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        SymbolIcon {
                            size: 14
                            color: devRow.isCurrent ? Theme.accent : "transparent"
                            name: "check"
                        }
                        BarText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            font.pixelSize: 11
                            font.weight: devRow.isCurrent ? Font.DemiBold : Font.Normal
                            color: devRow.isCurrent ? Theme.foreground : Theme.secondary
                            text: Audio.nodeLabel(devRow.modelData)
                        }
                    }
                }
            }
        }
    }
}
