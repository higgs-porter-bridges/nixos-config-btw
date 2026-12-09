import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property NotificationStore store
    required property bool showOnOutput
    readonly property int shadowPad: 18
    readonly property int cardWidth: Math.min(350, (screen?.width ?? 390) - 24)
    property var toastCards: []

    function syncToastCards() {
        const items = []
        for (let i = 0; i < toastList.count; i++) {
            const c = toastList.itemAt(i)
            if (c) items.push(c)
        }
        toastCards = items
    }

    visible: showOnOutput && store.toasts.length > 0
    anchors { top: true; right: true }
    margins { top: 0; right: 0 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardWidth + shadowPad + 10
    implicitHeight: column.implicitHeight + 10 + shadowPad
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    SystemClock { id: toastClock; precision: SystemClock.Minutes }

    BackgroundEffect.blurRegion: Region {
        Region {
            readonly property var c: window.toastCards[0] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
        Region {
            readonly property var c: window.toastCards[1] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
        Region {
            readonly property var c: window.toastCards[2] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
    }

    mask: Region {
        Region {
            readonly property var c: window.toastCards[0] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
        Region {
            readonly property var c: window.toastCards[1] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
        Region {
            readonly property var c: window.toastCards[2] ?? null
            item: c?.surfaceItem ?? null
            radius: c?.cardRadius ?? 0
        }
    }

    Column {
        id: column
        x: window.shadowPad
        y: 10
        width: window.cardWidth
        spacing: 10
        Repeater {
            id: toastList
            model: window.showOnOutput ? window.store.toasts : []
            onItemAdded: Qt.callLater(window.syncToastCards)
            onItemRemoved: Qt.callLater(window.syncToastCards)
            NotificationCard {
                required property var modelData
                width: column.width
                entry: modelData
                condensed: true
                now: toastClock.date
            }
        }
    }
}
