pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "."

Singleton {
    id: store

    property var entries: []
    property var _byId: ({})
    property int _nextId: 1
    property bool centerOpen: false
    property bool dnd: false

    readonly property var history: entries.filter(e => !e.isTransient)
    readonly property var toasts: entries.filter(e => e.showToast).slice(0, 3)
    readonly property bool unread: history.some(e => e.unread)
    readonly property int count: history.length

    function entryById(id) {
        return _byId[id] ?? null
    }

    function toggleDnd() {
        dnd = !dnd
        if (dnd) {
            for (const entry of entries) {
                if (!entry.critical) entry.showToast = false
            }
        }
    }

    function markRead() {
        for (const entry of history) {
            entry.unread = false
            entry.showToast = false
        }
    }

    function remove(entry) {
        if (!entry) return
        const id = entry.entryId
        entries = entries.filter(e => e !== entry)
        Qt.callLater(() => {
            const nextMap = Object.assign({}, store._byId)
            delete nextMap[id]
            store._byId = nextMap
            if (entry) entry.destroy()
        })
    }

    function clearHistory() {
        for (const entry of history.slice()) entry.dismiss()
    }

    function clearGroup(items) {
        for (const entry of items.slice()) entry.dismiss()
    }

    Component {
        id: entryTemplate
        NotificationEntry {}
    }

    NotificationServer {
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        persistenceSupported: true
        imageSupported: true
        onNotification: notice => {
            notice.tracked = true
            const id = store._nextId++
            const entry = entryTemplate.createObject(store, { store: store, notice: notice, entryId: id })
            store._byId = Object.assign({}, store._byId, { [id]: entry })
            store.entries = [entry].concat(store.entries)
            if (store.history.length > 100) {
                store.history[store.history.length - 1].dismiss()
            }
        }
    }
}
