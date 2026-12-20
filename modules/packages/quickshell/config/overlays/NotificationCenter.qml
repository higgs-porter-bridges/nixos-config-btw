import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../services"
import "../components"

DrawerOverlay {
    id: center

    namespace: "quickshell-notification-center"
    preferredWidth: 368
    minWidth: 290
    contentHeight: headerRow.height + bodyHeight + 36

    property var expandedGroups: ({})
    readonly property real maxBodyHeight: Math.max(160, center.height * 0.72)
    readonly property real bodyHeight: Notifications.count > 0
        ? Math.min(cards.implicitHeight, maxBodyHeight)
        : emptyState.implicitHeight

    onAboutToOpen: {
        expandedGroups = ({})
        viewport.contentY = 0
        Notifications.centerOpen = true
        Notifications.markRead()
    }

    onOpenChanged: {
        Notifications.centerOpen = open
        if (!open) expandedGroups = ({})
    }

    readonly property var groups: {
        if (!open) return []
        const map = {}
        const list = []
        for (const entry of Notifications.history) {
            const key = entry.app || "Notifications"
            if (!map[key]) {
                map[key] = { key: key, items: [] }
                list.push(map[key])
            }
            map[key].items.push(entry)
        }
        return list
    }

    function setGroupExpanded(key, expanded) {
        const next = Object.assign({}, expandedGroups)
        if (expanded) next[key] = true
        else delete next[key]
        expandedGroups = next
    }

    // Header bar
    RowLayout {
        id: headerRow
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
                height: 28
                spacing: 6

                BarText {
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    text: "Notifications"
                }

                Rectangle {
                    visible: Notifications.count > 0
                    implicitWidth: Math.max(20, countText.implicitWidth + 10)
                    implicitHeight: 18
                    radius: 9
                    color: Qt.alpha(Theme.accent, 0.20)
                    BarText {
                        id: countText
                        anchors.centerIn: parent
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Theme.accent
                        text: String(Notifications.count)
                    }
                }

                Item { Layout.fillWidth: true }

                GlassButton {
                    pillHeight: 24
                    active: Notifications.dnd
                    symbol: Notifications.dnd ? "notifications_off" : "notifications"
                    symbolFilled: Notifications.dnd
                    label: "DND"
                    accessibleName: Notifications.dnd ? "Disable Do Not Disturb" : "Enable Do Not Disturb"
                    onActivated: Notifications.toggleDnd()
                }

                GlassButton {
                    visible: Notifications.count > 0
                    pillHeight: 24
                    label: "Clear"
                    accessibleName: "Clear all notifications"
                    onActivated: Notifications.clearHistory()
                }

                GlassButton {
                    compact: true
                    pillHeight: 24
                    symbol: "close"
                    accessibleName: "Close notifications"
                    onActivated: center.close()
                }
            }

            // Empty state
            Item {
                id: emptyState
                visible: Notifications.count === 0
                anchors { top: headerRow.bottom; left: parent.left; right: parent.right; topMargin: 8; leftMargin: 14; rightMargin: 14 }
                implicitHeight: 88

                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    SymbolIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 24
                        color: Theme.muted
                        name: Notifications.dnd ? "notifications_off" : "notifications"
                    }
                    BarText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.secondary
                        text: Notifications.dnd ? "Do Not Disturb is active" : "All caught up"
                    }
                }
            }

            // Notification stacks list
            Flickable {
                id: viewport
                readonly property bool hasScrollbar: contentHeight > height + 1
                visible: Notifications.count > 0
                anchors {
                    top: headerRow.bottom
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                    topMargin: 10
                    bottomMargin: 12
                    leftMargin: 12
                    rightMargin: 12
                }
                contentWidth: width
                contentHeight: cards.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: GlassScrollBar {
                    active: viewport.hasScrollbar
                }

                Column {
                    id: cards
                    width: viewport.width - (viewport.hasScrollbar ? 8 : 0)
                    spacing: 8

                    move: Transition {
                        NumberAnimation { properties: "y"; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                    }

                    Repeater {
                        model: center.groups
                        delegate: Column {
                            id: groupColumn
                            required property var modelData
                            readonly property bool isStack: modelData.items.length > 1
                            readonly property bool expanded: isStack && !!center.expandedGroups[modelData.key]
                            width: cards.width
                            spacing: 6

                            RowLayout {
                                visible: groupColumn.expanded
                                width: parent.width
                                spacing: 6

                                BarText {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 4
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.secondary
                                    text: groupColumn.modelData.key + " (" + groupColumn.modelData.items.length + ")"
                                }

                                GlassButton {
                                    pillHeight: 22
                                    label: "Show less"
                                    onActivated: center.setGroupExpanded(groupColumn.modelData.key, false)
                                }

                                GlassButton {
                                    compact: true
                                    pillHeight: 22
                                    symbol: "close"
                                    accessibleName: "Clear " + groupColumn.modelData.key + " notifications"
                                    onActivated: Notifications.clearGroup(groupColumn.modelData.items)
                                }
                            }

                            NotificationCard {
                                visible: !groupColumn.expanded
                                width: parent.width
                                entry: groupColumn.modelData.items[0]
                                standalone: false
                                stackCount: groupColumn.modelData.items.length
                                onActivated: {
                                    if (groupColumn.isStack) center.setGroupExpanded(groupColumn.modelData.key, true)
                                }
                                onActionInvoked: center.close()
                            }

                            Repeater {
                                model: groupColumn.expanded ? groupColumn.modelData.items : []
                                delegate: NotificationCard {
                                    required property var modelData
                                    width: groupColumn.width
                                    entry: modelData
                                    standalone: false
                                    stackCount: 1
                                    onActionInvoked: center.close()
                                }
                            }
                        }
                    }
                }
            }
}
