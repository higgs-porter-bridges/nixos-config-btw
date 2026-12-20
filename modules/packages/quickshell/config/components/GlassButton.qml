import QtQuick
import QtQuick.Controls
import "../services"

AbstractButton {
    id: button

    property string label: ""
    property string symbol: ""
    property bool symbolFilled: false
    property string glyph: ""
    property string accessibleName: label || symbol || glyph
    property bool compact: false
    property bool frosted: false
    property bool active: false
    property bool danger: false
    property int pillHeight: compact ? 22 : frosted ? 30 : 26

    readonly property alias surfaceItem: bg
    readonly property real radius: bg.radius

    signal activated()

    padding: 0
    implicitHeight: pillHeight
    implicitWidth: compact
        ? implicitHeight
        : contentRow.implicitWidth + (frosted ? 24 : 18)
    focusPolicy: Qt.TabFocus
    Accessible.name: accessibleName
    onClicked: activated()

    HoverHandler { cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

    background: Rectangle {
        id: bg
        radius: height / 2
        color: {
            if (button.danger) {
                if (button.down) return Qt.alpha(Theme.danger, 0.36)
                if (button.hovered) return Qt.alpha(Theme.danger, 0.24)
                return Qt.alpha(Theme.danger, 0.14)
            }
            if (button.active) {
                if (button.down) return Qt.alpha(Theme.accent, 0.36)
                if (button.hovered) return Qt.alpha(Theme.accent, 0.28)
                return Qt.alpha(Theme.accent, 0.20)
            }
            if (button.frosted) {
                return button.down ? Theme.glassActive
                     : button.hovered ? Theme.glassHover
                     : Theme.glassBackground
            }
            if (button.compact) {
                return button.down ? Qt.alpha(Theme.fg0, 0.24)
                     : button.hovered ? Qt.alpha(Theme.fg0, 0.16)
                     : Qt.alpha(Theme.fg0, 0.08)
            }
            return button.down ? Qt.alpha(Theme.fg0, 0.24)
                 : button.hovered ? Qt.alpha(Theme.fg0, 0.17)
                 : Qt.alpha(Theme.fg0, 0.10)
        }
        border.width: button.visualFocus || button.frosted || button.active || button.danger ? 1 : 0
        border.color: {
            if (button.visualFocus) return Theme.accent
            if (button.danger) return Qt.alpha(Theme.danger, 0.45)
            if (button.active) return Qt.alpha(Theme.accent, 0.45)
            return Theme.glassBorder
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    contentItem: Item {
        implicitWidth: contentRow.implicitWidth
        implicitHeight: contentRow.implicitHeight

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: (button.symbol.length > 0 || button.glyph.length > 0) && button.label.length > 0 ? 6 : 0

            SymbolIcon {
                visible: button.symbol.length > 0
                anchors.verticalCenter: parent.verticalCenter
                name: button.symbol
                size: 15
                filled: button.symbolFilled
                color: button.danger ? Theme.danger
                     : button.active ? Theme.accent
                     : button.compact ? Theme.fg1
                     : Theme.foreground
            }

            BarText {
                visible: button.symbol.length === 0 && button.glyph.length > 0
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.fontIcon
                font.pixelSize: 13
                font.weight: Font.Normal
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideNone
                color: button.danger ? Theme.danger
                     : button.active ? Theme.accent
                     : button.compact ? Theme.fg1
                     : Theme.foreground
                text: button.glyph
            }

            BarText {
                visible: button.label.length > 0
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: button.compact ? 14 : 12
                font.weight: Font.Medium
                horizontalAlignment: Text.AlignHCenter
                color: button.danger ? Theme.danger
                     : button.active ? Theme.accent
                     : button.compact ? Theme.fg1
                     : Theme.foreground
                text: button.label
            }
        }
    }
}
