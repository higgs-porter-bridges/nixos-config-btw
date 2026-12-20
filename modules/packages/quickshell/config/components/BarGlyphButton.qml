import QtQuick
import "../services"

Item {
    id: root

    property string symbol: ""
    property bool symbolFilled: false
    property int symbolWeight: 400
    property string glyph: ""
    property string label: ""
    property bool labelChip: false
    property string accessibleName: label || symbol || glyph
    property string tooltipText: ""
    property bool active: false
    property bool danger: false
    property bool dimmed: false
    property bool badgeVisible: false
    property color badgeColor: Theme.accent
    property color accentColor: danger ? Theme.danger : Theme.accent
    property color glyphColor: {
        if (active) return accentColor
        if (danger && hoverHandler.hovered) return Theme.danger
        if (dimmed) return Theme.muted
        return Theme.foreground
    }
    property int glyphSize: 16
    property int pillSize: 28
    property real level: -1
    property bool checkable: false
    property bool checked: false

    readonly property bool hovered: hoverHandler.hovered

    signal activated()
    signal secondaryActivated()
    signal middleActivated()
    signal scrolled(int direction)
    signal tooltipHoverChanged(Item target, string text, bool isHovered)

    width: parent ? parent.width : Theme.barWidth
    height: pillSize + 2

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.checkable: checkable
    Accessible.checked: checked
    Accessible.onPressAction: if (enabled) activated()

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: root.pillSize
        height: root.pillSize
        radius: Theme.radiusSm
        color: {
            if (root.active) {
                return hoverHandler.hovered
                    ? Qt.alpha(root.accentColor, 0.24)
                    : Qt.alpha(root.accentColor, 0.16)
            }
            if (hoverHandler.hovered && root.enabled) {
                return root.danger
                    ? Qt.alpha(Theme.danger, 0.15)
                    : Qt.alpha(Theme.fg0, 0.10)
            }
            return "transparent"
        }
        border.width: root.active ? 1 : 0
        border.color: Qt.alpha(root.accentColor, 0.34)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    // Optional slim vertical level meter (e.g. volume) inside the right edge of the pill
    Rectangle {
        id: levelTrack
        visible: root.level >= 0
        anchors {
            right: pill.right
            rightMargin: 3
            verticalCenter: pill.verticalCenter
        }
        width: 2
        height: 12
        radius: 1
        color: Qt.alpha(Theme.fg0, 0.14)

        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: Math.max(2, Math.round(parent.height * Math.max(0, Math.min(1, root.level))))
            radius: 1
            color: root.dimmed ? Theme.muted : root.accentColor

            Behavior on height {
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
        }
    }

    SymbolIcon {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.level >= 0 ? -2 : 0
        visible: root.symbol.length > 0
        name: root.symbol
        size: root.glyphSize
        filled: root.symbolFilled
        weight: root.symbolWeight
        color: root.glyphColor
    }

    BarText {
        anchors.centerIn: parent
        visible: root.symbol.length === 0 && root.glyph.length > 0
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

    Rectangle {
        anchors.centerIn: parent
        visible: root.symbol.length === 0 && root.glyph.length === 0 && root.label.length > 0
        width: root.labelChip ? 24 : labelText.implicitWidth
        height: root.labelChip ? 18 : labelText.implicitHeight
        radius: 5
        color: root.labelChip
            ? (root.active ? Qt.alpha(root.accentColor, 0.20) : Qt.alpha(Theme.fg0, 0.08))
            : "transparent"
        border.width: root.labelChip ? 1 : 0
        border.color: root.labelChip
            ? (root.active ? Qt.alpha(root.accentColor, 0.42) : Theme.glassCapsuleBorder)
            : "transparent"

        BarText {
            id: labelText
            anchors.centerIn: parent
            font.pixelSize: root.labelChip ? 9 : 10
            font.weight: Font.Bold
            font.letterSpacing: root.labelChip ? 0.4 : 0
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideNone
            color: root.glyphColor
            text: root.label

            Behavior on color {
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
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
