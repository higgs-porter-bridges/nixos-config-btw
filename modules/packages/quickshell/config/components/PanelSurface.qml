import QtQuick
import "../services"

Rectangle {
    radius: Theme.radiusLg
    color: Theme.glassBackground
    border.width: 1
    border.color: Theme.glassBorder

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
}
