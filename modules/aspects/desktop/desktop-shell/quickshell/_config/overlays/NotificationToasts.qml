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

    ListModel {
        id: toastModel
    }

    function syncToastCards() {
        const items = []
        for (let i = 0; i < toastList.count; i++) {
            const c = toastList.itemAt(i)
            if (c) items.push(c)
        }
        toastCards = items
    }

    // Incrementally diff toastModel so existing visible toasts keep their hover state and don't re-animate.
    function syncToastModel() {
        const desired = window.showOnOutput ? Notifications.toasts : []
        const desiredIds = desired.map(e => e.entryId)

        for (let i = toastModel.count - 1; i >= 0; i--) {
            if (desiredIds.indexOf(toastModel.get(i).entryId) === -1) {
                toastModel.remove(i)
            }
        }

        for (let i = 0; i < desired.length; i++) {
            const id = desired[i].entryId
            let curIdx = -1
            for (let j = i; j < toastModel.count; j++) {
                if (toastModel.get(j).entryId === id) {
                    curIdx = j
                    break
                }
            }
            if (curIdx === -1) {
                toastModel.insert(i, { entryId: id })
            } else if (curIdx !== i) {
                toastModel.move(curIdx, i, 1)
            }
        }

        Qt.callLater(window.syncToastCards)
    }

    onShowOnOutputChanged: syncToastModel()
    Component.onCompleted: syncToastModel()

    Connections {
        target: Notifications
        function onToastsChanged() { window.syncToastModel() }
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

    visible: showOnOutput && toastModel.count > 0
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
            model: toastModel
            onItemAdded: Qt.callLater(window.syncToastCards)
            onItemRemoved: Qt.callLater(window.syncToastCards)

            delegate: NotificationCard {
                id: toastCard
                required property int entryId
                readonly property NotificationEntry entryObj: Notifications.entryById(entryId)
                width: column.width
                entry: entryObj
                condensed: true
                standalone: true
                pauseOnHover: true

                onActionInvoked: if (entryObj) entryObj.showToast = false
                onActivated: if (entryObj) entryObj.showToast = false
            }
        }
    }
}
