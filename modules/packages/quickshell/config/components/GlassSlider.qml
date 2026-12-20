import QtQuick
import "../services"

Item {
    id: slider

    property real value: 0
    property bool interactive: true
    property bool muted: false
    property color fillColor: muted ? Theme.muted : Theme.accent
    property int trackHeight: 6
    property real wheelStep: 0.05

    readonly property bool pressed: dragArea.pressed
    readonly property real clampedValue: Math.max(0, Math.min(1, value))

    signal moved(real newValue)

    implicitHeight: 22
    implicitWidth: 160

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: slider.trackHeight
        radius: height / 2
        color: Qt.alpha(Theme.fg0, 0.14)

        Rectangle {
            id: fill
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: Math.max(height, track.width * slider.clampedValue)
            visible: slider.clampedValue > 0.002
            radius: height / 2
            color: slider.fillColor

            Behavior on width {
                enabled: !slider.pressed
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
        }
    }

    Rectangle {
        id: knob
        visible: slider.interactive
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(track.width - width, track.width * slider.clampedValue - width / 2))
        width: dragArea.containsMouse || dragArea.pressed ? 14 : 10
        height: width
        radius: width / 2
        color: Theme.fg0
        opacity: dragArea.containsMouse || dragArea.pressed ? 1.0 : 0.85

        Behavior on width {
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on x {
            enabled: !slider.pressed
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: slider.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function updateFromMouse(mx) {
            if (track.width <= 0) return
            const ratio = Math.max(0, Math.min(1, mx / track.width))
            slider.moved(ratio)
        }

        onPressed: mouse => updateFromMouse(mouse.x)
        onPositionChanged: mouse => { if (pressed) updateFromMouse(mouse.x) }
    }

    WheelHandler {
        enabled: slider.interactive
        onWheel: event => {
            const dir = event.angleDelta.y > 0 ? 1 : event.angleDelta.y < 0 ? -1 : 0
            if (dir !== 0) {
                slider.moved(Math.max(0, Math.min(1, slider.clampedValue + dir * slider.wheelStep)))
            }
        }
    }
}
