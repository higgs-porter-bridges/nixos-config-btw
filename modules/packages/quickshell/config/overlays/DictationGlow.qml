import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: root

    property bool active: false
    property bool transcribing: false
    property bool _manualToggle: false
    property real shaderTime: 0.0

    property real animProgress: active ? 1.0 : 0.0
    Behavior on animProgress {
        NumberAnimation {
            duration: root.active ? 220 : 280
            easing.type: root.active ? Easing.OutCubic : Easing.InOutCubic
        }
    }

    property real transcribingProgress: transcribing ? 1.0 : 0.0
    Behavior on transcribingProgress {
        NumberAnimation {
            duration: 180
            easing.type: Easing.InOutCubic
        }
    }

    function _focusTargetScreen() {
        const target = Niri.screenForFocusedOutput()
        if (target) screen = target
    }

    function _stopPolling() {
        statusDelayTimer.stop()
        statusPollTimer.stop()
        maxTranscribeTimer.stop()
    }

    function finish() {
        _stopPolling()
        _manualToggle = false
        transcribing = false
        active = false
    }

    function start() {
        _stopPolling()
        _focusTargetScreen()
        _manualToggle = false
        transcribing = false
        active = true
    }

    function stop() {
        if (!active) return
        if (_manualToggle) {
            finish()
            return
        }
        transcribing = true
        maxTranscribeTimer.restart()
        statusDelayTimer.restart()
    }

    function toggle() {
        if (active) {
            finish()
            return
        }
        _stopPolling()
        _focusTargetScreen()
        _manualToggle = true
        transcribing = false
        active = true
    }

    visible: active || animProgress > 0.001
    onVisibleChanged: {
        if (!visible) shaderTime = 0.0
    }
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-dictation-glow"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Fully click-through so pointer and keyboard input always reach the focused window.
    mask: Region {}

    FrameAnimation {
        running: root.visible
        onTriggered: {
            const dt = Math.min(frameTime, 0.05)
            root.shaderTime = (root.shaderTime + dt * (1.0 + 0.35 * root.transcribingProgress)) % 3600.0
        }
    }

    // Wait briefly after key release so Hex transitions into transcribing/idle before polling.
    Timer {
        id: statusDelayTimer
        interval: 100
        onTriggered: {
            if (!root.transcribing) return
            if (!hexStatusProc.running) hexStatusProc.running = true
            statusPollTimer.start()
        }
    }

    Timer {
        id: statusPollTimer
        interval: 120
        repeat: true
        onTriggered: {
            if (!root.transcribing) {
                stop()
                return
            }
            if (!hexStatusProc.running) hexStatusProc.running = true
        }
    }

    // Safety cutoff so the overlay can never stay stuck if Hex exits or hangs.
    Timer {
        id: maxTranscribeTimer
        interval: 9000
        onTriggered: root.finish()
    }

    Process {
        id: hexStatusProc
        command: ["hex", "status", "--json"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (!root.transcribing) return
                try {
                    const data = JSON.parse(text)
                    const state = String(
                        data?.dictation?.state ??
                        data?.state ??
                        ""
                    ).toLowerCase()
                    const busy = state === "recording" ||
                                 state === "starting" ||
                                 state === "stopping" ||
                                 state === "transcribing"
                    if (!busy) root.finish()
                } catch (_err) {
                    root.finish()
                }
            }
        }
        onExited: (exitCode, _exitStatus) => {
            if (root.transcribing && exitCode !== 0) root.finish()
        }
    }

    ShaderEffect {
        id: edgeShader
        anchors.fill: parent

        readonly property vector2d resolution: Qt.vector2d(width, height)
        readonly property real time: root.shaderTime
        readonly property real progress: root.animProgress
        readonly property real transcribing: root.transcribingProgress
        readonly property color colorPeak: Theme.fg0
        readonly property color colorMid: Theme.fg2
        readonly property color colorDim: Theme.fg3
        readonly property color colorShadow: Theme.bg0

        fragmentShader: Qt.resolvedUrl("../shaders/dictation_edge.frag.qsb")
    }
}
