import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Scope {
    id: entry
    required property var store
    required property Notification notice
    required property int entryId
    property var archive: ({})
    property date received: new Date()
    property bool unread: false
    property bool showToast: false
    property bool hovered: false

    readonly property string app: notice?.appName || archive.app || ""
    readonly property string appIcon: notice?.appIcon ?? archive.appIcon ?? ""
    readonly property string image: notice?.image ?? archive.image ?? ""
    readonly property string title: notice?.summary ?? archive.title ?? ""
    readonly property string body: notice?.body ?? archive.body ?? ""
    readonly property bool critical: notice ? notice.urgency === NotificationUrgency.Critical : !!archive.critical
    readonly property bool isTransient: notice?.transient ?? false

    readonly property var defaultAction: {
        const list = notice?.actions ?? []
        return list.find(a => a.identifier === "default") ?? null
    }
    readonly property var buttonActions: {
        const list = notice?.actions ?? []
        return list.filter(a => a.identifier !== "default" && (a.text || "").length > 0)
    }

    property int _timeoutMs: 0
    property bool _hasTimer: false
    property bool _announceQueued: false

    function queueUpdate() {
        if (_announceQueued) return
        _announceQueued = true
        Qt.callLater(() => {
            entry._announceQueued = false
            if (!entry.notice) return
            entry.received = new Date()
            entry.announce(false)
        })
    }

    function announce(replay) {
        if (!notice) return
        const suppressToast = replay || (store.centerOpen && !isTransient) || (store.dnd && !critical)
        showToast = !suppressToast
        unread = !store.centerOpen && !isTransient
        const timeout = notice.expireTimeout
        timer.stop()
        _hasTimer = false
        if (timeout > 0 || (timeout < 0 && !critical)) {
            _timeoutMs = timeout > 0 ? timeout : 6000
            _hasTimer = true
            timer.interval = _timeoutMs
            if (!hovered) timer.start()
        }
    }

    function invokeDefault() {
        if (!defaultAction) return false
        defaultAction.invoke()
        return true
    }

    function dismiss() {
        if (notice) notice.dismiss()
        else store.remove(entry)
    }

    onHoveredChanged: {
        if (!showToast || !_hasTimer) return
        if (hovered) {
            timer.stop()
        } else {
            timer.interval = Math.min(_timeoutMs, 2500)
            timer.start()
        }
    }

    Component.onCompleted: announce(notice.lastGeneration)

    Timer {
        id: timer
        onTriggered: {
            entry.showToast = false
            // Default-timeout notifications remain actionable in the notification center.
            if (entry.notice && (entry.isTransient || entry.notice.expireTimeout > 0)) {
                entry.notice.expire()
            }
        }
    }

    Connections {
        target: entry.notice
        function onSummaryChanged() { entry.queueUpdate() }
        function onBodyChanged() { entry.queueUpdate() }
        function onExpireTimeoutChanged() { entry.queueUpdate() }
        function onUrgencyChanged() { entry.queueUpdate() }
        function onClosed(reason) {
            timer.stop()
            entry.showToast = false
            if (reason === NotificationCloseReason.Expired && !entry.isTransient) {
                entry.archive = {
                    app: entry.app,
                    appIcon: entry.appIcon,
                    image: entry.image,
                    title: entry.title,
                    body: entry.body,
                    critical: entry.critical
                }
                entry.notice = null
            } else {
                entry.store.remove(entry)
            }
        }
    }
}
