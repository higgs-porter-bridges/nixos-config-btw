import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "Palette.js" as Palette

PopupWindow {
    id: center
    required property PanelWindow panel
    required property NotificationStore store
    anchor.window: panel
    anchor.rect.x: panel.width - implicitWidth - 10
    anchor.rect.y: panel.height + 8
    grabFocus: true
    color: "transparent"
    implicitWidth: Math.min(380, panel.width - 20)
    implicitHeight: viewport.y + viewport.height + 8
    BackgroundEffect.blurRegion: Region { item: surface; radius: surface.radius }
    onVisibleChanged: {
        if (visible) {
            if (store.openCenter && store.openCenter !== center) store.openCenter.visible = false
            store.openCenter = center
            store.markRead()
        } else if (store.openCenter === center) {
            store.openCenter = null
        }
    }
    Connections {
        target: center.panel
        function onVisibleChanged() { if (!center.panel.visible) center.visible = false }
    }
    PanelSurface {
        id: surface
        anchors.fill: parent
        Shortcut {
            sequence: "Escape"
            context: Qt.ApplicationShortcut
            enabled: center.visible
            onActivated: center.visible = false
        }
        RowLayout {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 14; topMargin: 14 }
            BarText { Layout.fillWidth: true; font.pixelSize: 17; font.weight: Font.DemiBold; text: "Notifications" }
            NotificationButton {
                visible: center.store.history.length > 0
                label: "Clear all"
                onActivated: center.store.clearHistory()
            }
        }
        Rectangle {
            id: rule
            anchors { top: header.bottom; topMargin: 12; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            color: Palette.bg3
        }
        Flickable {
            id: viewport
            anchors { top: rule.bottom; topMargin: 2; left: parent.left; right: parent.right; leftMargin: 4; rightMargin: 4 }
            height: Math.min(contentHeight, center.panel.screen.height * 0.55)
            contentHeight: cards.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: cards
                width: viewport.width
                BarText {
                    visible: center.store.history.length === 0
                    width: parent.width
                    height: 72
                    horizontalAlignment: Text.AlignHCenter
                    color: Palette.secondary
                    text: "No notifications"
                }
                Repeater {
                    model: center.visible ? center.store.history : []
                    Column {
                        required property int index
                        required property var modelData
                        width: cards.width
                        Rectangle {
                            visible: index > 0
                            x: 58
                            width: Math.max(0, parent.width - x - 12)
                            height: 1
                            color: Palette.bg3
                        }
                        NotificationCard {
                            width: parent.width
                            entry: parent.modelData
                        }
                    }
                }
            }
        }
    }
}
