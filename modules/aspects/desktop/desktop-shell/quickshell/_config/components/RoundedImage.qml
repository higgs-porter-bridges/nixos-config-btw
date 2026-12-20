import QtQuick
import QtQuick.Effects

Item {
    id: root

    property url source: ""
    property real radius: 8
    property int fillMode: Image.PreserveAspectCrop
    property real imageOpacity: 1.0

    readonly property alias status: img.status

    Image {
        id: img
        anchors.fill: parent
        visible: false
        asynchronous: true
        smooth: true
        mipmap: true
        fillMode: root.fillMode
        readonly property int dprW: Math.max(1, Math.ceil(width * (Screen.devicePixelRatio || 1)))
        readonly property int dprH: Math.max(1, Math.ceil(height * (Screen.devicePixelRatio || 1)))
        sourceSize: Qt.size(dprW, dprH)
        source: root.source
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: img.status === Image.Ready
        source: img
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        opacity: root.imageOpacity

        Behavior on opacity {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }
}
