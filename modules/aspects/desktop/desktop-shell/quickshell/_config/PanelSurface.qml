import QtQuick
import "Palette.js" as Palette

Rectangle {
    radius: 16
    color: Qt.alpha(Palette.background, 0.65)
    border.width: 1
    border.color: Qt.alpha(Palette.border, 0.45)
}
