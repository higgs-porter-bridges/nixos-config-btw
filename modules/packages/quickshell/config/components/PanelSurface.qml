import QtQuick
import "../services"

Rectangle {
    id: root

    property bool showRim: true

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

    // Subtle top-lit liquid glass sheen
    Rectangle {
        visible: root.showRim
        anchors { fill: parent; margins: 1 }
        radius: Math.max(0, root.radius - 1)
        z: 0
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.fg0, 0.055) }
            GradientStop { position: 0.35; color: Qt.alpha(Theme.fg0, 0.012) }
            GradientStop { position: 0.7; color: "transparent" }
        }
    }

    // Crisp 1px inner specular rim highlight
    Rectangle {
        visible: root.showRim
        anchors { fill: parent; margins: 1 }
        radius: Math.max(0, root.radius - 1)
        z: 100
        color: "transparent"
        border.width: 1
        border.color: Theme.glassRim
    }
}
