import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

PanelWindow {
    id: osd

    property bool open: false
    property string kind: "volume"
    property real fraction: 0
    property bool isMuted: false
    property string glyph: "󰕾"
    property string label: ""

    property real animProgress: open ? 1 : 0
    Behavior on animProgress {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    function showOsd(k, frac, muted, iconGlyph, textLabel) {
        const target = Niri.screenForFocusedOutput()
        if (target) screen = target
        kind = k
        fraction = Math.max(0, Math.min(1, frac))
        isMuted = muted
        glyph = iconGlyph
        label = textLabel
        open = true
        hideTimer.restart()
    }

    visible: open || animProgress > 0
    color: "transparent"
    anchors { bottom: true }
    margins.bottom: 36
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 272
    implicitHeight: 74
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Click-through so OSD never intercepts pointer input
    mask: Region {}
    BackgroundEffect.blurRegion: Region { item: pill; radius: pill.radius }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: osd.open = false
    }

    Connections {
        target: Audio
        function onOsdTriggered(k, frac, muted, iconGlyph, textLabel) {
            osd.showOsd(k, frac, muted, iconGlyph, textLabel)
        }
    }

    Connections {
        target: Brightness
        function onOsdTriggered(k, frac, muted, iconGlyph, textLabel) {
            osd.showOsd(k, frac, muted, iconGlyph, textLabel)
        }
    }

    Item {
        anchors.fill: parent
        opacity: osd.animProgress

        RectangularShadow {
            anchors.fill: pill
            radius: pill.radius
            blur: 22
            offset.y: 6
            color: Theme.shadowColor
        }

        PanelSurface {
            id: pill
            anchors.centerIn: parent
            width: 244
            height: 46
            radius: height / 2

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 12

                BarText {
                    font.family: Theme.fontIcon
                    font.pixelSize: 17
                    font.weight: Font.Normal
                    color: osd.isMuted ? Theme.muted : Theme.accent
                    text: osd.glyph
                }

                GlassSlider {
                    Layout.fillWidth: true
                    interactive: false
                    value: osd.isMuted ? 0 : osd.fraction
                    muted: osd.isMuted
                    trackHeight: 5
                }

                BarText {
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: osd.isMuted ? Theme.muted : Theme.secondary
                    text: osd.label
                }
            }
        }
    }
}
