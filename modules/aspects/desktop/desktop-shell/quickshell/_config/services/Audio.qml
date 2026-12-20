pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: audio

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property var sinks: Pipewire.nodes.values.filter(n => n && n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n && n.audio && !n.isSink && !n.isStream)

    readonly property bool sinkReady: !!sink?.ready && !!sink?.audio
    readonly property bool sourceReady: !!source?.ready && !!source?.audio

    readonly property real volume: sinkReady ? Math.max(0, sink.audio.volume) : 0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: sinkReady ? sink.audio.muted : true
    readonly property bool playbackActive: sinkReady && !muted && sinkLinks.linkGroups.some(lg =>
        lg && lg.source && lg.source.isStream && lg.state === PwLinkState.Active
    )

    readonly property real micVolume: sourceReady ? Math.max(0, source.audio.volume) : 0
    readonly property int micVolumePercent: Math.round(micVolume * 100)
    readonly property bool micMuted: sourceReady ? source.audio.muted : true
    readonly property bool micInUse: sourceReady && sourceLinks.linkGroups.some(lg =>
        lg && lg.target && lg.target.isStream && lg.state === PwLinkState.Active
    )

    readonly property string volumeSymbol: {
        if (!sinkReady || muted) return "volume_off"
        if (volume <= 0.005) return "volume_mute"
        if (volume < 0.50) return "volume_down"
        return "volume_up"
    }
    readonly property string micSymbol: (!sourceReady || micMuted) ? "mic_off" : "mic"

    readonly property string volumeGlyph: {
        if (!sinkReady || muted || volume <= 0.005) return "󰝟"
        if (volume < 0.34) return "󰕿"
        if (volume < 0.67) return "󰖀"
        return "󰕾"
    }
    readonly property string micGlyph: (!sourceReady || micMuted) ? "󰍭" : "󰍬"

    signal osdTriggered(string kind, real fraction, bool isMuted, string glyph, string label)

    property bool _readyForOsd: false
    property int _lastSinkId: -1
    property int _lastSourceId: -1
    property real _lastSinkVol: -1
    property bool _lastSinkMuted: false
    property bool _lastSourceMuted: false

    Timer {
        id: initGrace
        interval: 900
        running: true
        onTriggered: {
            audio._lastSinkId = audio.sink ? audio.sink.id : -1
            audio._lastSourceId = audio.source ? audio.source.id : -1
            audio._lastSinkVol = audio.volume
            audio._lastSinkMuted = audio.muted
            audio._lastSourceMuted = audio.micMuted
            audio._readyForOsd = true
        }
    }

    PwNodeLinkTracker {
        id: sinkLinks
        node: audio.sink
    }

    PwNodeLinkTracker {
        id: sourceLinks
        node: audio.source
    }

    PwObjectTracker {
        objects: {
            const list = []
            if (audio.sink) list.push(audio.sink)
            if (audio.source) list.push(audio.source)
            for (const n of audio.sinks) if (list.indexOf(n) === -1) list.push(n)
            for (const n of audio.sources) if (list.indexOf(n) === -1) list.push(n)
            return list
        }
    }

    function nodeLabel(node) {
        if (!node) return "Unavailable"
        return node.nickname || node.description || node.name || "Audio Device"
    }

    function setVolume(fraction) {
        if (!sinkReady) return
        const clamped = Math.max(0, Math.min(1.0, fraction))
        if (sink.audio.muted && clamped > 0) sink.audio.muted = false
        sink.audio.volume = clamped
    }

    function adjustVolume(delta) {
        if (!sinkReady) return
        setVolume(volume + delta)
    }

    function toggleMute() {
        if (!sinkReady) return
        sink.audio.muted = !sink.audio.muted
    }

    function setMicVolume(fraction) {
        if (!sourceReady) return
        const clamped = Math.max(0, Math.min(1.0, fraction))
        if (source.audio.muted && clamped > 0) source.audio.muted = false
        source.audio.volume = clamped
    }

    function adjustMicVolume(delta) {
        if (!sourceReady) return
        setMicVolume(micVolume + delta)
    }

    function toggleMicMute() {
        if (!sourceReady) return
        source.audio.muted = !source.audio.muted
    }

    function setDefaultSink(node) {
        if (node) Pipewire.preferredDefaultAudioSink = node
    }

    function setDefaultSource(node) {
        if (node) Pipewire.preferredDefaultAudioSource = node
    }

    function emitVolumeOsd() {
        if (!sinkReady) return
        osdTriggered("volume", Math.min(1, volume), muted, volumeSymbol, muted ? "Muted" : volumePercent + "%")
    }

    function emitMicOsd() {
        if (!sourceReady) return
        osdTriggered("mic", micMuted ? 0 : Math.min(1, micVolume), micMuted, micSymbol, micMuted ? "Mic muted" : "Mic live")
    }

    onSinkChanged: {
        _lastSinkId = sink ? sink.id : -1
        _lastSinkVol = volume
        _lastSinkMuted = muted
    }

    onSourceChanged: {
        _lastSourceId = source ? source.id : -1
        _lastSourceMuted = micMuted
    }

    Connections {
        target: audio.sink?.audio ?? null
        function onVolumesChanged() {
            if (!audio._readyForOsd || !audio.sink || audio.sink.id !== audio._lastSinkId) {
                audio._lastSinkVol = audio.volume
                return
            }
            if (Math.abs(audio.volume - audio._lastSinkVol) >= 0.005) {
                audio._lastSinkVol = audio.volume
                audio.emitVolumeOsd()
            }
        }
        function onMutedChanged() {
            if (!audio._readyForOsd || !audio.sink || audio.sink.id !== audio._lastSinkId) {
                audio._lastSinkMuted = audio.muted
                return
            }
            if (audio.muted !== audio._lastSinkMuted) {
                audio._lastSinkMuted = audio.muted
                audio.emitVolumeOsd()
            }
        }
    }

    Connections {
        target: audio.source?.audio ?? null
        function onMutedChanged() {
            if (!audio._readyForOsd || !audio.source || audio.source.id !== audio._lastSourceId) {
                audio._lastSourceMuted = audio.micMuted
                return
            }
            if (audio.micMuted !== audio._lastSourceMuted) {
                audio._lastSourceMuted = audio.micMuted
                audio.emitMicOsd()
            }
        }
    }
}
