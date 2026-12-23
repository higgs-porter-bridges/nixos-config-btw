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
    property real enterProgress: 0
    property int selectedIndex: 0
    property string pendingActionId: ""

    signal suspendRequested()

    NumberAnimation {
        id: enterAnim
        target: power
        property: "enterProgress"
        from: 0
        to: 1
        duration: 140
        easing.type: Easing.OutCubic
    }

    onOpenChanged: {
        if (open) {
            enterProgress = 0
            enterAnim.restart()
        } else {
            enterAnim.stop()
            enterProgress = 0
        }
    }

    readonly property var actions: [
        { id: "suspend", label: "Suspend", symbol: "bedtime", key: "S", danger: false, confirm: false },
        { id: "reboot", label: "Reboot", symbol: "restart_alt", key: "R", danger: true, confirm: true },
        { id: "poweroff", label: "Power Off", symbol: "power_settings_new", key: "P", danger: true, confirm: true }
    ]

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
        if (action.id === "suspend") {
            suspendRequested()
        } else if (action.id === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"])
        } else if (action.id === "poweroff") {
            Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-power-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: scrim }

    // Blur and dim secondary monitors while the power menu is open
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: power.open && !!power.screen && modelData !== power.screen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell-power-menu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: Region { item: otherScrim }

            Rectangle {
                id: otherScrim
                anchors.fill: parent
                color: Qt.alpha(Theme.bg0, 0.28)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: power.close()
            }
        }
    }

    // Dimmed blurred backdrop scrim
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Qt.alpha(Theme.bg0, 0.28)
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
            } else if (event.key === Qt.Key_L && !(event.modifiers & Qt.ControlModifier)) {
                power.pendingActionId = ""
                power.selectedIndex = (power.selectedIndex + 1) % power.actions.length
                event.accepted = true
            } else if (event.key === Qt.Key_S) {
                power.triggerAction(power.actions[0])
                event.accepted = true
            } else if (event.key === Qt.Key_R) {
                power.triggerAction(power.actions[1])
                event.accepted = true
            } else if (event.key === Qt.Key_P) {
                power.triggerAction(power.actions[2])
                event.accepted = true
            }
        }

        Item {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: (1 - power.enterProgress) * 8
            width: card.implicitWidth
            height: card.implicitHeight
            scale: 0.96 + 0.04 * power.enterProgress
            opacity: power.enterProgress

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 28
                offset.y: 10
                color: Theme.shadowColor
            }

            PanelSurface {
                id: card
                anchors.fill: parent
                radius: Theme.radiusXl
                implicitWidth: tilesRow.implicitWidth + 28
                implicitHeight: layout.implicitHeight + 24

                ColumnLayout {
                    id: layout
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 14
                        topMargin: 12
                        bottomMargin: 12
                    }
                    spacing: 12

                    Row {
                        id: tilesRow
                        Layout.alignment: Qt.AlignHCenter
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
                                    return Theme.glassSurface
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

                                    SymbolIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        size: 26
                                        filled: tile.selected || tileHover.hovered || tile.confirming
                                        color: tile.confirming || (tile.modelData.danger && (tile.selected || tileHover.hovered))
                                            ? Theme.danger
                                            : (tile.selected || tileHover.hovered)
                                                ? Theme.accent
                                                : Theme.foreground
                                        name: tile.modelData.symbol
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
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: power.pendingActionId.length > 0 ? Theme.danger : Theme.muted
                        text: {
                            if (power.pendingActionId === "reboot") return "Reboot? Enter, R, or click · Esc to cancel"
                            if (power.pendingActionId === "poweroff") return "Power off? Enter, P, or click · Esc to cancel"
                            return "Use arrows or S / R / P · Esc to close"
                        }
                    }
                }
            }
        }
    }
}
