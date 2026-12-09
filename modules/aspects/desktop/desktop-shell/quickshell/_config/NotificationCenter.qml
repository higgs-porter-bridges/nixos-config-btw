import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "Palette.js" as Palette

PanelWindow {
    id: center
    required property PanelWindow panel
    required property NotificationStore store

    screen: panel.screen
    visible: false
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-notification-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property int shadowPad: 18
    readonly property int cardWidth: Math.min(350, (center.width || 420) - panel.width - 28)
    property var expandedGroups: ({})
    property var blurTargets: []

    readonly property var groups: {
        if (!center.visible) return []
        const map = {}
        const list = []
        for (const entry of center.store.history) {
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
        Qt.callLater(refreshBlurTargets)
    }

    function clearGroup(items) {
        for (const entry of items.slice()) entry.dismiss()
    }

    function refreshBlurTargets() {
        if (!center.visible || center.store.history.length === 0) {
            blurTargets = []
            return
        }
        const collected = []
        const viewTop = viewport.contentY
        const viewBottom = viewport.contentY + viewport.height
        for (let i = 0; i < groupRepeater.count; i++) {
            const groupItem = groupRepeater.itemAt(i)
            if (!groupItem || !groupItem.visible) continue
            const top = cards.y + groupItem.y
            const bottom = top + groupItem.height
            if (bottom <= viewTop || top >= viewBottom) continue
            groupItem.collectBlurSurfaces(collected)
        }
        blurTargets = collected
    }

    onVisibleChanged: {
        if (visible) {
            if (store.openCenter && store.openCenter !== center) store.openCenter.visible = false
            store.openCenter = center
            store.markRead()
            viewport.contentY = 0
            Qt.callLater(refreshBlurTargets)
        } else {
            expandedGroups = ({})
            blurTargets = []
            if (store.openCenter === center) store.openCenter = null
        }
    }

    onGroupsChanged: Qt.callLater(refreshBlurTargets)

    SystemClock { id: centerClock; precision: SystemClock.Minutes }

    Connections {
        target: center.panel
        function onVisibleChanged() { if (!center.panel.visible) center.visible = false }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: center.visible
        onActivated: center.visible = false
    }

    BackgroundEffect.blurRegion: Region {
        Region {
            Region { readonly property var t: center.blurTargets[0] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[1] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[2] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[3] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[4] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[5] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[6] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[7] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[8] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[9] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[10] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[11] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[12] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[13] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[14] ?? null; item: t; radius: t?.radius ?? 0 }
            Region { readonly property var t: center.blurTargets[15] ?? null; item: t; radius: t?.radius ?? 0 }
            Region {
                item: viewport
                intersection: Intersection.Intersect
            }
        }
        Region {
            item: center.visible && center.store.history.length === 0 ? emptyCard : null
            radius: emptyCard.radius
        }
        Region {
            item: center.visible && center.store.history.length > 0 ? clearPill.surfaceItem : null
            radius: clearPill.radius
        }
        Region {
            item: center.visible ? closePill.surfaceItem : null
            radius: closePill.radius
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: center.visible = false
    }

    Column {
        id: stackContainer
        x: Math.max(0, center.panel.width + 14 - center.shadowPad)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: center.cardWidth + center.shadowPad * 2
        spacing: 12

        Item {
            visible: center.store.history.length === 0
            width: parent.width
            height: emptyCard.height + center.shadowPad

            RectangularShadow {
                anchors.fill: emptyCard
                radius: emptyCard.radius
                blur: 20
                offset.y: 6
                color: Qt.alpha(Palette.bg0, 0.45)
            }

            PanelSurface {
                id: emptyCard
                x: center.shadowPad
                y: center.shadowPad / 2
                width: center.cardWidth
                height: 76
                TapHandler {}
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    BarText {
                        font.family: "0xProto Nerd Font"
                        font.pixelSize: 16
                        font.weight: Font.Normal
                        color: Palette.secondary
                        text: "󰂜"
                    }
                    BarText {
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Palette.secondary
                        text: "No Notifications"
                    }
                }
            }
        }

        Flickable {
            id: viewport
            visible: center.store.history.length > 0
            width: parent.width
            height: Math.min(contentHeight, Math.max(120, center.height * 0.76))
            contentWidth: width
            contentHeight: cards.implicitHeight + center.shadowPad * 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            onContentYChanged: Qt.callLater(center.refreshBlurTargets)
            onHeightChanged: Qt.callLater(center.refreshBlurTargets)

            Column {
                id: cards
                x: center.shadowPad
                y: center.shadowPad
                width: center.cardWidth
                spacing: 10
                onImplicitHeightChanged: Qt.callLater(center.refreshBlurTargets)

                Repeater {
                    id: groupRepeater
                    model: center.groups
                    onItemAdded: Qt.callLater(center.refreshBlurTargets)
                    onItemRemoved: Qt.callLater(center.refreshBlurTargets)

                    Column {
                        id: groupColumn
                        required property var modelData
                        readonly property bool isStack: modelData.items.length > 1
                        readonly property bool expanded: isStack && !!center.expandedGroups[modelData.key]
                        width: cards.width
                        spacing: 8

                        function collectBlurSurfaces(out) {
                            if (groupColumn.expanded) {
                                if (showLessBtn.visible) out.push(showLessBtn.surfaceItem)
                                if (clearGroupBtn.visible) out.push(clearGroupBtn.surfaceItem)
                                for (let i = 0; i < expandedRepeater.count; i++) {
                                    const c = expandedRepeater.itemAt(i)
                                    if (c && c.surfaceItem) out.push(c.surfaceItem)
                                }
                            } else if (collapsedCard.visible) {
                                out.push(collapsedCard.surfaceItem)
                            }
                        }

                        RowLayout {
                            visible: groupColumn.expanded
                            width: parent.width
                            spacing: 6

                            BarText {
                                Layout.fillWidth: true
                                Layout.leftMargin: 6
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Palette.foreground
                                text: groupColumn.modelData.key
                            }
                            NotificationButton {
                                id: showLessBtn
                                frosted: true
                                pillHeight: 24
                                label: "Show less"
                                onActivated: center.setGroupExpanded(groupColumn.modelData.key, false)
                            }
                            NotificationButton {
                                id: clearGroupBtn
                                compact: true
                                frosted: true
                                pillHeight: 24
                                label: "×"
                                accessibleName: "Clear " + groupColumn.modelData.key + " notifications"
                                onActivated: center.clearGroup(groupColumn.modelData.items)
                            }
                        }

                        NotificationCard {
                            id: collapsedCard
                            visible: !groupColumn.expanded
                            width: parent.width
                            entry: groupColumn.modelData.items[0]
                            stackCount: groupColumn.modelData.items.length
                            now: centerClock.date
                            onActivated: {
                                if (groupColumn.isStack) center.setGroupExpanded(groupColumn.modelData.key, true)
                            }
                        }

                        Repeater {
                            id: expandedRepeater
                            model: groupColumn.expanded ? groupColumn.modelData.items : []
                            onItemAdded: Qt.callLater(center.refreshBlurTargets)
                            onItemRemoved: Qt.callLater(center.refreshBlurTargets)
                            NotificationCard {
                                required property var modelData
                                width: groupColumn.width
                                entry: modelData
                                stackCount: 1
                                now: centerClock.date
                            }
                        }
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Item {
                visible: center.store.history.length > 0
                width: clearPill.implicitWidth
                height: clearPill.implicitHeight
                RectangularShadow {
                    anchors.fill: clearPill
                    radius: clearPill.radius
                    blur: 16
                    offset.y: 4
                    color: Qt.alpha(Palette.bg0, 0.45)
                }
                NotificationButton {
                    id: clearPill
                    frosted: true
                    pillHeight: 32
                    label: "Clear All"
                    onActivated: center.store.clearHistory()
                }
            }

            Item {
                width: closePill.implicitWidth
                height: closePill.implicitHeight
                RectangularShadow {
                    anchors.fill: closePill
                    radius: closePill.radius
                    blur: 16
                    offset.y: 4
                    color: Qt.alpha(Palette.bg0, 0.45)
                }
                NotificationButton {
                    id: closePill
                    compact: true
                    frosted: true
                    pillHeight: 32
                    label: "×"
                    accessibleName: "Close notifications"
                    onActivated: center.visible = false
                }
            }
        }
    }
}
