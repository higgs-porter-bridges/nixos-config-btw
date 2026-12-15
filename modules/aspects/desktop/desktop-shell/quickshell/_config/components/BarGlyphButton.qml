import QtQuick
import "../services"

Item {
    id: root

    property string glyph: ""
    property string label: ""
    property string accessibleName: label || glyph
    property string tooltipText: ""
    property bool active: false
    property bool dimmed: false
    property bool badgeVisible: false
    property color badgeColor: Theme.accent
    property color glyphColor: active ? Theme.accent : dimmed ? Theme.muted : Theme.foreground
    property int glyphSize: 15
    property bool checkable: false
    property bool checked: false

    readonly property bool hovered: hoverHandler.hovered

    signal activated()
    signal secondaryActivated()
    signal middleActivated()
    signal scrolled(int direction)
    signal tooltipHoverChanged(Item target, string text, bool isHovered)

    width: parent ? parent.width : Theme.barWidth
    height: 28

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.checkable: checkable
    Accessible.checked: checked
    Accessible.onPressAction: if (enabled) activated()

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: 26
        height: 26
        radius: Theme.radiusSm
        color: {
            if (root.active) return hoverHandler.hovered ? Qt.alpha(Theme.accent, 0.24) : Qt.alpha(Theme.accent, 0.16)
            if (hoverHandler.hovered && root.enabled) return Qt.alpha(Theme.fg0, 0.11)
            return "transparent"
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    BarText {
        anchors.centerIn: parent
        visible: root.glyph.length > 0
        font.family: Theme.fontIcon
        font.pixelSize: root.glyphSize
        font.weight: Font.Normal
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideNone
        color: root.glyphColor
        text: root.glyph

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    BarText {
        anchors.centerIn: parent
        visible: root.glyph.length === 0 && root.label.length > 0
        font.pixelSize: 10
        font.weight: Font.Bold
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideNone
        color: root.glyphColor
        text: root.label

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    Rectangle {
        visible: root.badgeVisible
        width: 5
        height: 5
        radius: 2.5
        color: root.badgeColor
        anchors {
            top: pill.top
            right: pill.right
            topMargin: 3
            rightMargin: 3
        }
    }

    HoverHandler {
        id: hoverHandler
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onHoveredChanged: {
            if (root.tooltipText.length > 0) {
                root.tooltipHoverChanged(root, root.tooltipText, hovered)
            }
        }
    }

    onTooltipTextChanged: {
        if (hoverHandler.hovered && tooltipText.length > 0) {
            root.tooltipHoverChanged(root, tooltipText, true)
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: if (root.enabled) root.activated()
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: if (root.enabled) root.secondaryActivated()
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: if (root.enabled) root.middleActivated()
    }

    WheelHandler {
        onWheel: event => {
            if (!root.enabled) return
            const dir = event.angleDelta.y > 0 ? 1 : event.angleDelta.y < 0 ? -1 : 0
            if (dir !== 0) root.scrolled(dir)
        }
    }
}
