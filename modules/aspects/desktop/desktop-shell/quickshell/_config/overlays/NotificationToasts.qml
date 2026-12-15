import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: window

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

    component ToastRegion: Region {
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

    visible: showOnOutput && Notifications.toasts.length > 0
    anchors { top: true; right: true }
    margins { top: 0; right: 0 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardWidth + shadowPad + 12
    implicitHeight: column.implicitHeight + 12 + shadowPad
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    BackgroundEffect.blurRegion: ToastRegion {}
    mask: ToastRegion {}

    Column {
        id: column
        x: window.shadowPad
        y: 12
        width: window.cardWidth
        spacing: 10

        move: Transition {
            NumberAnimation { properties: "y"; duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }

        Repeater {
            id: toastList
            model: window.showOnOutput ? Notifications.toasts : []
            onItemAdded: Qt.callLater(window.syncToastCards)
            onItemRemoved: Qt.callLater(window.syncToastCards)

            delegate: NotificationCard {
                id: toastCard
                required property var modelData
                width: column.width
                entry: modelData
                condensed: true
                standalone: true
                pauseOnHover: true

                opacity: 0

                Component.onCompleted: enterAnim.start()

                NumberAnimation {
                    id: enterAnim
                    target: toastCard
                    property: "opacity"
                    from: 0; to: 1
                    duration: Theme.animNormal
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
