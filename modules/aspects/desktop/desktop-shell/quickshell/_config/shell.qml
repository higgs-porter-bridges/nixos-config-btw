//@ pragma ShellId niri-status-bar
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io

import "services"
import "bar"
import "overlays"

ShellRoot {
    id: shell

    readonly property bool launcherOpen: !!launcherLoader.item?.open
    readonly property bool audioMixerOpen: !!audioMixerLoader.item?.open
    readonly property bool controlCenterOpen: !!controlCenterLoader.item?.open
    readonly property bool powerMenuOpen: !!powerMenuLoader.item?.open

    function closeOverlays(except) {
        if (except !== "launcher" && launcherLoader.item?.open) launcherLoader.item.close()
        if (except !== "audioMixer" && audioMixerLoader.item?.open) audioMixerLoader.item.close()
        if (except !== "notifications" && notificationsLoader.item?.open) notificationsLoader.item.close()
        if (except !== "controlCenter" && controlCenterLoader.item?.open) controlCenterLoader.item.close()
        if (except !== "power" && powerMenuLoader.item?.open) powerMenuLoader.item.close()
    }

    function targetScreen(output) {
        return output ?? Niri.screenForFocusedOutput()
    }

    function ensureOverlay(loader) {
        if (!loader.item) loader.active = true
        return loader.item
    }

    function openLauncher(output) {
        closeOverlays("launcher")
        const item = ensureOverlay(launcherLoader)
        if (item) item.openOn(targetScreen(output))
    }

    function toggleLauncher(output) {
        if (launcherLoader.item?.open) {
            launcherLoader.item.close()
            return
        }
        openLauncher(output)
    }

    function toggleAudioMixer(output) {
        if (audioMixerLoader.item?.open) {
            audioMixerLoader.item.close()
            return
        }
        closeOverlays("audioMixer")
        const item = ensureOverlay(audioMixerLoader)
        if (item) item.openOn(targetScreen(output))
    }

    function toggleNotifications(output) {
        if (notificationsLoader.item?.open) {
            notificationsLoader.item.close()
            return
        }
        closeOverlays("notifications")
        const item = ensureOverlay(notificationsLoader)
        if (item) item.openOn(targetScreen(output))
    }

    function toggleControlCenter(output) {
        if (controlCenterLoader.item?.open) {
            controlCenterLoader.item.close()
            return
        }
        closeOverlays("controlCenter")
        const item = ensureOverlay(controlCenterLoader)
        if (item) item.openOn(targetScreen(output))
    }

    function togglePowerMenu(output) {
        if (powerMenuLoader.item?.open) {
            powerMenuLoader.item.close()
            return
        }
        closeOverlays("power")
        const item = ensureOverlay(powerMenuLoader)
        if (item) item.openOn(targetScreen(output))
    }

    function lockSession() {
        closeOverlays("")
        lockScreen.lock()
    }

    function suspendSession() {
        closeOverlays("")
        lockScreen.lockAndSuspend()
    }

    // Lazily preloaded overlays (async in frame gaps; instant on first access)
    LazyLoader {
        id: launcherLoader
        loading: true
        AppLauncher {}
    }

    LazyLoader {
        id: audioMixerLoader
        loading: true
        AudioMixer {}
    }

    LazyLoader {
        id: notificationsLoader
        loading: true
        NotificationCenter {}
    }

    LazyLoader {
        id: controlCenterLoader
        loading: true
        ControlCenter {
            onLockRequested: shell.lockSession()
            onPowerMenuRequested: shell.togglePowerMenu(Niri.screenForFocusedOutput())
        }
    }

    LazyLoader {
        id: powerMenuLoader
        loading: true
        PowerMenu {
            onLockRequested: shell.lockSession()
            onSuspendRequested: shell.suspendSession()
        }
    }

    OsdWindow { id: osd }
    DictationGlow { id: dictationGlow }
    LockScreen { id: lockScreen }
    PolkitDialog { id: polkit }

    // IPC endpoints for Niri keybinds & scripts
    IpcHandler {
        target: "launcher"
        function toggle(): void { shell.toggleLauncher(null) }
    }

    IpcHandler {
        target: "audioMixer"
        function toggle(): void { shell.toggleAudioMixer(null) }
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { shell.toggleNotifications(null) }
        function toggleDnd(): void { Notifications.toggleDnd() }
        function clear(): void { Notifications.clearHistory() }
    }

    IpcHandler {
        target: "controlCenter"
        function toggle(): void { shell.toggleControlCenter(null) }
    }

    IpcHandler {
        target: "power"
        function toggle(): void { shell.togglePowerMenu(null) }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { shell.lockSession() }
    }

    IpcHandler {
        target: "brightness"
        function step(delta: int): void { Brightness.step(delta) }
    }

    IpcHandler {
        target: "dictation"
        function start(): void { dictationGlow.start() }
        function stop(): void { dictationGlow.stop() }
        function toggle(): void { dictationGlow.toggle() }
    }

    // Per-monitor status bar & notification toasts
    Variants {
        model: Quickshell.screens
        StatusBar {
            launcherOpen: shell.launcherOpen
            audioMixerOpen: shell.audioMixerOpen
            controlCenterOpen: shell.controlCenterOpen
            powerMenuOpen: shell.powerMenuOpen
            onOpenLauncher: output => shell.openLauncher(output)
            onToggleAudioMixer: output => shell.toggleAudioMixer(output)
            onToggleNotifications: output => shell.toggleNotifications(output)
            onToggleControlCenter: output => shell.toggleControlCenter(output)
            onTogglePowerMenu: output => shell.togglePowerMenu(output)
        }
    }
}
