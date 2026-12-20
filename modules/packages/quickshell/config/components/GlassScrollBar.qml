import QtQuick
import QtQuick.Controls
import "../services"

ScrollBar {
    id: root

    property bool active: false

    policy: active ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
    width: 4
    padding: 0

    contentItem: Rectangle {
        implicitWidth: 4
        radius: 2
        color: root.pressed ? Theme.accent
             : root.hovered ? Qt.alpha(Theme.fg0, 0.42)
             : Qt.alpha(Theme.fg0, 0.22)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    background: Item {}
}
