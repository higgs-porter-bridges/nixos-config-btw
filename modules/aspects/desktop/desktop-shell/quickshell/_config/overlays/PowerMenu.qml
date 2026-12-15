import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

PanelWindow {
    id: power

    property bool open: false
    property int selectedIndex: 0
    property string pendingActionId: ""

    signal lockRequested()

    readonly property var actions: [
        { id: "lock", label: "Lock", glyph: "󰌾", key: "L", danger: false, confirm: false },
        { id: "suspend", label: "Suspend", glyph: "󰤄", key: "S", danger: false, confirm: false },
        { id: "reboot", label: "Reboot", glyph: "󰜉", key: "R", danger: true, confirm: true },
        { id: "poweroff", label: "Power Off", glyph: "󰐥", key: "P", danger: true, confirm: true }
    ]

    property real animProgress: open ? 1 : 0
    Behavior on animProgress {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    function openOn(output) {
        if (output) screen = output
        selectedIndex = 0
        pendingActionId = ""
        open = true
        focusScope.forceActiveFocus()
    }

    function close() {
        pendingActionId = ""
        open = false
    }

    function triggerAction(action) {
        if (!action) return
        if (action.confirm && pendingActionId !== action.id) {
            pendingActionId = action.id
            selectedIndex = actions.findIndex(a => a.id === action.id)
            return
        }
        close()
        if (action.id === "lock") {
            lockRequested()
        } else if (action.id === "suspend") {
            lockRequested()
            Quickshell.execDetached(["systemctl", "suspend"])
        } else if (action.id === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"])
        } else if (action.id === "poweroff") {
            Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }

    visible: open || animProgress > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-power-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    // Subtle dim scrim
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg0, 0.28 * power.animProgress)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!card.contains(mapToItem(card, mouse.x, mouse.y))) power.close()
        }
    }

    FocusScope {
        id: focusScope
        anchors.fill: parent
        focus: power.open

        Keys.onEscapePressed: {
            if (power.pendingActionId.length > 0) power.pendingActionId = ""
            else power.close()
        }
        Keys.onLeftPressed: {
            power.pendingActionId = ""
            power.selectedIndex = (power.selectedIndex - 1 + power.actions.length) % power.actions.length
        }
        Keys.onRightPressed: {
            power.pendingActionId = ""
            power.selectedIndex = (power.selectedIndex + 1) % power.actions.length
        }
        Keys.onTabPressed: {
            power.pendingActionId = ""
            power.selectedIndex = (power.selectedIndex + 1) % power.actions.length
        }
        Keys.onBacktabPressed: {
            power.pendingActionId = ""
            power.selectedIndex = (power.selectedIndex - 1 + power.actions.length) % power.actions.length
        }
        Keys.onReturnPressed: power.triggerAction(power.actions[power.selectedIndex])
        Keys.onEnterPressed: power.triggerAction(power.actions[power.selectedIndex])
        Keys.onPressed: event => {
            if (event.key === Qt.Key_H) {
                power.pendingActionId = ""
                power.selectedIndex = (power.selectedIndex - 1 + power.actions.length) % power.actions.length
                event.accepted = true
            } else if (event.key === Qt.Key_L && (event.modifiers & Qt.ControlModifier)) {
                event.accepted = false
            } else if (event.key === Qt.Key_L) {
                power.triggerAction(power.actions[0])
                event.accepted = true
            } else if (event.key === Qt.Key_S) {
                power.triggerAction(power.actions[1])
                event.accepted = true
            } else if (event.key === Qt.Key_R) {
                power.triggerAction(power.actions[2])
                event.accepted = true
            } else if (event.key === Qt.Key_P) {
                power.triggerAction(power.actions[3])
                event.accepted = true
            }
        }

        Item {
            anchors.centerIn: parent
            width: card.implicitWidth
            height: card.implicitHeight
            opacity: power.animProgress

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 28
                offset.y: 10
                color: Theme.shadowColor
            }

            PanelSurface {
                id: card
                radius: Theme.radiusXl
                implicitWidth: layout.implicitWidth + 28
                implicitHeight: layout.implicitHeight + 24

                ColumnLayout {
                    id: layout
                    anchors.centerIn: parent
                    spacing: 12

                    Row {
                        spacing: 10

                        Repeater {
                            model: power.actions
                            delegate: Rectangle {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool selected: index === power.selectedIndex
                                readonly property bool confirming: power.pendingActionId === modelData.id

                                width: 88
                                height: 86
                                radius: Theme.radiusMd
                                color: {
                                    if (confirming) return Qt.alpha(Theme.danger, 0.28)
                                    if (selected || tileHover.hovered) {
                                        return modelData.danger
                                            ? Qt.alpha(Theme.danger, 0.16)
                                            : Qt.alpha(Theme.accent, 0.18)
                                    }
                                    return Qt.alpha(Theme.surface, 0.52)
                                }
                                border.width: 1
                                border.color: {
                                    if (confirming) return Qt.alpha(Theme.danger, 0.72)
                                    if (selected || tileHover.hovered) {
                                        return modelData.danger
                                            ? Qt.alpha(Theme.danger, 0.48)
                                            : Qt.alpha(Theme.accent, 0.48)
                                    }
                                    return Theme.glassSubtleBorder
                                }

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                                Behavior on border.color {
                                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }

                                Accessible.role: Accessible.Button
                                Accessible.name: modelData.label
                                Accessible.onPressAction: power.triggerAction(modelData)

                                HoverHandler {
                                    id: tileHover
                                    cursorShape: Qt.PointingHandCursor
                                    onHoveredChanged: if (hovered) power.selectedIndex = tile.index
                                }
                                TapHandler {
                                    onTapped: power.triggerAction(tile.modelData)
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8

                                    BarText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 24
                                        font.weight: Font.Normal
                                        color: tile.confirming || (tile.modelData.danger && (tile.selected || tileHover.hovered))
                                            ? Theme.danger
                                            : (tile.selected || tileHover.hovered)
                                                ? Theme.accent
                                                : Theme.foreground
                                        text: tile.modelData.glyph

                                        Behavior on color {
                                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                        }
                                    }

                                    BarText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        font.pixelSize: 12
                                        font.weight: tile.selected ? Font.DemiBold : Font.Medium
                                        color: tile.confirming ? Theme.danger : Theme.foreground
                                        text: tile.modelData.label
                                    }
                                }

                                // Subtle shortcut key badge
                                BarText {
                                    anchors { top: parent.top; right: parent.right; topMargin: 6; rightMargin: 8 }
                                    font.pixelSize: 9
                                    font.weight: Font.Medium
                                    color: Theme.muted
                                    text: tile.modelData.key
                                }
                            }
                        }
                    }

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: power.pendingActionId.length > 0 ? Theme.danger : Theme.muted
                        text: {
                            if (power.pendingActionId === "reboot") return "Press Enter or click Reboot again to confirm · Esc to cancel"
                            if (power.pendingActionId === "poweroff") return "Press Enter or click Power Off again to confirm · Esc to cancel"
                            return "Use arrows or L / S / R / P · Esc to close"
                        }
                    }
                }
            }
        }
    }
}
