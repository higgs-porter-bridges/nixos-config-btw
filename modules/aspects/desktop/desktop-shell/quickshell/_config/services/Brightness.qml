pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: brightness

    property bool available: false
    property int level: 50
    property string displayModel: ""

    readonly property real fraction: Math.max(0, Math.min(1, level / 100))
    readonly property string symbol: level < 34 ? "brightness_low" : level < 67 ? "brightness_medium" : "brightness_high"
    readonly property string glyph: level < 34 ? "󰃞" : level < 67 ? "󰃟" : "󰃠"

    signal osdTriggered(string kind, real fraction, bool isMuted, string glyph, string label)

    property int _pendingLevel: -1

    function refresh() {
        if (!infoProc.running) infoProc.running = true
    }

    function setLevel(value, showOsd) {
        const clamped = Math.max(0, Math.min(100, Math.round(value)))
        level = clamped
        available = true
        _pendingLevel = clamped
        applyDebounce.restart()
        if (showOsd) {
            osdTriggered("brightness", clamped / 100, false, symbol, clamped + "%")
        }
    }

    function step(delta) {
        if (available) {
            setLevel(level + delta, true)
        } else {
            const arg = (delta >= 0 ? "+" : "") + String(delta)
            Quickshell.execDetached(["raito", "set", arg])
            refreshTimer.restart()
        }
    }

    Timer {
        id: applyDebounce
        interval: 90
        onTriggered: {
            if (brightness._pendingLevel < 0) return
            const target = brightness._pendingLevel
            brightness._pendingLevel = -1
            if (setProc.running) {
                brightness._pendingLevel = target
                applyDebounce.restart()
                return
            }
            setProc.command = ["raito", "set", String(target)]
            setProc.running = true
        }
    }

    Timer {
        id: refreshTimer
        interval: 350
        onTriggered: brightness.refresh()
    }

    Process {
        id: infoProc
        command: ["raito", "info"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const match = text.match(/Brightness\s+(\d+)/)
                if (match) {
                    brightness.level = Math.max(0, Math.min(100, parseInt(match[1], 10)))
                    brightness.available = true
                }
                const modelMatch = text.match(/Model\s+(.+)/)
                if (modelMatch) brightness.displayModel = modelMatch[1].trim()
            }
        }
    }

    Process {
        id: setProc
        onExited: {
            if (brightness._pendingLevel >= 0) applyDebounce.restart()
        }
    }

    Component.onCompleted: refresh()
}
