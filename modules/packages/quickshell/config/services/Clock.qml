pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // Primary minute-precision clock shared by the bar, toasts, and notification center
    readonly property date now: minuteClock.date
    readonly property string hours: Qt.formatDateTime(minuteClock.date, "HH")
    readonly property string minutes: Qt.formatDateTime(minuteClock.date, "mm")
    readonly property string time: Qt.formatDateTime(minuteClock.date, "HH:mm")
    readonly property string weekdayShort: Qt.formatDateTime(minuteClock.date, "ddd")
    readonly property string dayNumber: Qt.formatDateTime(minuteClock.date, "dd")
    readonly property string fullDate: Qt.formatDateTime(minuteClock.date, "dddd, MMMM d")

    SystemClock {
        id: minuteClock
        precision: SystemClock.Minutes
    }
}
