import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PopupWindow {
    id: tip

    required property PanelWindow barWindow
    property Item anchorItem: null
    property string text: ""
    property bool open: false

    property real animProgress: open ? 1 : 0
    Behavior on animProgress {
        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    function showFor(item, label) {
        if (!item || !label) {
            hide()
            return
        }
        anchorItem = item
        text = label
        if (open) {
            anchor.updateAnchor()
        } else {
            showDelay.restart()
        }
    }

    function hideFor(item) {
        if (anchorItem === item) hide()
    }

    function hide() {
        showDelay.stop()
        open = false
    }

    visible: (open || animProgress > 0) && anchorItem !== null && text.length > 0
    color: "transparent"
    implicitWidth: Math.ceil(pill.implicitWidth) + 8
    implicitHeight: Math.ceil(pill.implicitHeight) + 8

    BackgroundEffect.blurRegion: Region { item: pill; radius: pill.radius }

    anchor {
        window: tip.barWindow
        item: tip.anchorItem
        edges: Edges.Right
        gravity: Edges.Right
        margins.left: 6
    }

    Timer {
        id: showDelay
        interval: 280
        onTriggered: {
            if (tip.anchorItem && tip.text.length > 0) {
                tip.open = true
            }
        }
    }

    PanelSurface {
        id: pill
        anchors.centerIn: parent
        implicitWidth: labelText.implicitWidth + 20
        implicitHeight: 26
        radius: Theme.radiusSm
        opacity: tip.animProgress

        BarText {
            id: labelText
            anchors.centerIn: parent
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.foreground
            text: tip.text
        }
    }
}
