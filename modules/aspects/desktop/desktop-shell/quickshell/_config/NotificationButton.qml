import QtQuick
import QtQuick.Controls
import "Palette.js" as Palette

AbstractButton {
    id: button
    required property string label
    property string accessibleName: label
    property bool compact: false
    signal activated()
    implicitHeight: compact ? 22 : 26
    implicitWidth: compact ? implicitHeight : textItem.implicitWidth + 20
    focusPolicy: Qt.TabFocus
    Accessible.name: accessibleName
    onClicked: activated()

    background: Rectangle {
        radius: height / 2
        color: button.down ? Palette.border : button.hovered ? Palette.hover
            : button.compact ? "transparent" : Palette.bg3
        border.width: button.visualFocus ? 1 : 0
        border.color: Palette.accent
    }
    contentItem: BarText {
        id: textItem
        font.pixelSize: button.compact ? 16 : 12
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignHCenter
        color: button.compact ? Palette.secondary : Palette.foreground
        text: button.label
    }
}
