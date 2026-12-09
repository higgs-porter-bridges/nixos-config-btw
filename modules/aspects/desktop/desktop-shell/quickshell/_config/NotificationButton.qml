import QtQuick
import QtQuick.Controls
import "Palette.js" as Palette

AbstractButton {
    id: button
    required property string label
    property string accessibleName: label
    property bool compact: false
    property bool frosted: false
    property int pillHeight: compact ? 22 : frosted ? 30 : 24
    readonly property alias surfaceItem: bg
    readonly property real radius: bg.radius
    signal activated()
    implicitHeight: pillHeight
    implicitWidth: compact ? implicitHeight : textItem.implicitWidth + (frosted ? 26 : 18)
    focusPolicy: Qt.TabFocus
    Accessible.name: accessibleName
    onClicked: activated()

    background: Rectangle {
        id: bg
        radius: height / 2
        color: {
            if (button.frosted) {
                return button.down ? Qt.alpha(Palette.hover, 0.8)
                     : button.hovered ? Qt.alpha(Palette.surface, 0.78)
                     : Qt.alpha(Palette.background, 0.65)
            }
            if (button.compact) {
                return button.down ? Qt.alpha(Palette.fg0, 0.24)
                     : button.hovered ? Qt.alpha(Palette.fg0, 0.16)
                     : Qt.alpha(Palette.fg0, 0.08)
            }
            return button.down ? Qt.alpha(Palette.fg0, 0.24)
                 : button.hovered ? Qt.alpha(Palette.fg0, 0.18)
                 : Qt.alpha(Palette.fg0, 0.11)
        }
        border.width: button.visualFocus || button.frosted ? 1 : 0
        border.color: button.visualFocus ? Palette.accent : Qt.alpha(Palette.border, 0.45)
    }
    contentItem: BarText {
        id: textItem
        font.pixelSize: button.compact ? 14 : 12
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignHCenter
        color: button.compact ? Palette.fg1 : Palette.foreground
        text: button.label
    }
}
