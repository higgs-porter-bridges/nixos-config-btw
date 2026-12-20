pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: spectrum

    readonly property bool wantsAudio: Audio.playbackActive || Media.isPlaying
    property bool processActive: false
    property bool hasSignal: false

    readonly property bool active: processActive && hasSignal

    property vector4d bands0: Qt.vector4d(0, 0, 0, 0)
    property vector4d bands1: Qt.vector4d(0, 0, 0, 0)
    property vector4d bands2: Qt.vector4d(0, 0, 0, 0)
    property vector4d bands3: Qt.vector4d(0, 0, 0, 0)
    property real energy: 0.0
    property real time: 0.0

    property var _smooth: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    readonly property string _configPath: Qt.resolvedUrl("../cava.conf").toString().replace(/^file:\/\//, "")

    function _resetBands() {
        _smooth = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        bands0 = Qt.vector4d(0, 0, 0, 0)
        bands1 = Qt.vector4d(0, 0, 0, 0)
        bands2 = Qt.vector4d(0, 0, 0, 0)
        bands3 = Qt.vector4d(0, 0, 0, 0)
        energy = 0.0
        time = 0.0
    }

    onWantsAudioChanged: {
        if (wantsAudio) {
            stopGrace.stop()
            processActive = true
        } else {
            stopGrace.restart()
        }
    }

    Component.onCompleted: {
        if (wantsAudio) processActive = true
    }

    Timer {
        id: stopGrace
        interval: 1200
        onTriggered: {
            if (!spectrum.wantsAudio) {
                spectrum.hasSignal = false
                spectrum.processActive = false
                spectrum._resetBands()
            }
        }
    }

    Timer {
        id: silenceTimer
        interval: 1400
        onTriggered: {
            spectrum.hasSignal = false
        }
    }

    Process {
        id: cavaProc
        running: spectrum.processActive
        command: ["cava", "-p", spectrum._configPath]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";")
                if (parts.length < 16) return

                const s = spectrum._smooth
                let peak = 0.0
                let sum = 0.0

                for (let i = 0; i < 16; i++) {
                    const raw = Math.min(1.0, Math.max(0.0, (parseInt(parts[i], 10) || 0) / 100.0))
                    // Fast attack, smooth phosphor decay
                    const k = raw > s[i] ? 0.58 : 0.24
                    const v = s[i] + (raw - s[i]) * k
                    s[i] = v < 0.002 ? 0.0 : v
                    if (v > peak) peak = v
                    sum += v
                }

                if (peak > 0.015) {
                    if (!spectrum.hasSignal) spectrum.hasSignal = true
                    silenceTimer.stop()
                } else if (spectrum.hasSignal && !silenceTimer.running) {
                    silenceTimer.start()
                }

                if (spectrum.hasSignal) {
                    spectrum.bands0 = Qt.vector4d(s[0], s[1], s[2], s[3])
                    spectrum.bands1 = Qt.vector4d(s[4], s[5], s[6], s[7])
                    spectrum.bands2 = Qt.vector4d(s[8], s[9], s[10], s[11])
                    spectrum.bands3 = Qt.vector4d(s[12], s[13], s[14], s[15])
                    spectrum.energy = Math.min(1.0, (sum / 16.0) * 1.45)
                    spectrum.time = (spectrum.time + 0.01667) % 3600.0
                }
            }
        }
    }
}
