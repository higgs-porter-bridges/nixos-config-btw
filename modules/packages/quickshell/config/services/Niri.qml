pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: state

    property var workspaces: []
    property var activeByOutput: ({})
    property var windowByWorkspace: ({})
    property var occupiedWorkspaces: ({})
    property var workspaceWindowCounts: ({})
    property var urgentWorkspaces: ({})
    property var windowTitles: ({})
    property var windowWorkspaces: ({})
    property string focusedOutput: ""
    property bool overviewOpen: false

    property var keyboardLayouts: []
    property int keyboardLayoutIndex: 0
    readonly property string keyboardLayoutName: keyboardLayouts[keyboardLayoutIndex] ?? ""
    readonly property bool hasMultipleLayouts: keyboardLayouts.length > 1
    readonly property string keyboardLayoutShort: formatLayoutShort(keyboardLayoutName)

    function formatLayoutShort(name) {
        if (!name) return ""
        const paren = name.match(/\(([A-Z]{2})\)/)
        if (paren) return paren[1]
        const lower = name.toLowerCase()
        if (lower.startsWith("english")) return "US"
        if (lower.startsWith("serbian")) return "RS"
        if (lower.startsWith("german")) return "DE"
        if (lower.startsWith("french")) return "FR"
        if (lower.startsWith("spanish")) return "ES"
        if (lower.startsWith("russian")) return "RU"
        if (lower.startsWith("japanese")) return "JP"
        return name.replace(/[^A-Za-z]/g, "").slice(0, 2).toUpperCase()
    }

    function sendAction(actionObj) {
        if (!commands.connected) return
        commands.write(JSON.stringify({ Action: actionObj }) + "\n")
        commands.flush()
    }

    function focusWorkspace(id) {
        sendAction({ FocusWorkspace: { reference: { Id: id } } })
    }

    function focusWorkspaceUp() {
        sendAction({ FocusWorkspaceUp: { skip_animation: false } })
    }

    function focusWorkspaceDown() {
        sendAction({ FocusWorkspaceDown: { skip_animation: false } })
    }

    function switchKeyboardLayout() {
        sendAction({ SwitchLayout: { layout: "Next" } })
    }

    function toggleOverview() {
        sendAction({ ToggleOverview: {} })
    }

    function screenForFocusedOutput() {
        return Quickshell.screens.find(s => s.name === focusedOutput) ?? Quickshell.screens[0] ?? null
    }

    function workspaceActiveTitle(wsId) {
        const winId = windowByWorkspace[wsId]
        if (winId === null || winId === undefined) return ""
        return windowTitles[winId] ?? ""
    }

    function recomputeOccupied(winWsMap, wsList, wsWinMap) {
        const occ = {}
        const counts = {}
        for (const key in winWsMap) {
            const wsId = winWsMap[key]
            if (wsId !== null && wsId !== undefined) {
                occ[wsId] = true
                counts[wsId] = (counts[wsId] || 0) + 1
            }
        }
        if (wsWinMap) {
            for (const wsKey in wsWinMap) {
                const activeWin = wsWinMap[wsKey]
                if (activeWin !== null && activeWin !== undefined) {
                    occ[wsKey] = true
                    if (!counts[wsKey]) counts[wsKey] = 1
                }
            }
        }
        if (wsList) {
            for (const ws of wsList) {
                if (ws.active_window_id !== null && ws.active_window_id !== undefined) {
                    occ[ws.id] = true
                    if (!counts[ws.id]) counts[ws.id] = 1
                }
            }
        }
        occupiedWorkspaces = occ
        workspaceWindowCounts = counts
    }

    function update(event) {
        if (!event || typeof event !== "object") return

        if (event.WorkspacesChanged) {
            const items = event.WorkspacesChanged.workspaces.slice().sort((a, b) => a.idx - b.idx)
            const active = {}
            const windows = {}
            const urgent = {}
            for (const ws of items) {
                if (ws.is_active) active[ws.output] = ws.id
                if (ws.is_focused) focusedOutput = ws.output
                windows[ws.id] = ws.active_window_id
                if (ws.is_urgent) urgent[ws.id] = true
            }
            activeByOutput = active
            windowByWorkspace = windows
            urgentWorkspaces = urgent
            workspaces = items
            recomputeOccupied(windowWorkspaces, items, windows)
        } else if (event.WorkspaceActivated) {
            const ev = event.WorkspaceActivated
            const ws = workspaces.find(w => w.id === ev.id)
            if (ws) {
                if (ev.focused) focusedOutput = ws.output
                activeByOutput = Object.assign({}, activeByOutput, { [ws.output]: ws.id })
            }
        } else if (event.WorkspaceActiveWindowChanged) {
            const change = event.WorkspaceActiveWindowChanged
            const nextWinByWs = Object.assign({}, windowByWorkspace, { [change.workspace_id]: change.active_window_id })
            windowByWorkspace = nextWinByWs
            recomputeOccupied(windowWorkspaces, workspaces, nextWinByWs)
        } else if (event.WorkspaceUrgencyChanged) {
            const ev = event.WorkspaceUrgencyChanged
            const next = Object.assign({}, urgentWorkspaces)
            if (ev.urgent) next[ev.id] = true
            else delete next[ev.id]
            urgentWorkspaces = next
        } else if (event.WindowsChanged) {
            const titles = {}
            const winWs = {}
            for (const w of event.WindowsChanged.windows) {
                titles[w.id] = w.title || w.app_id || ""
                winWs[w.id] = w.workspace_id
            }
            windowTitles = titles
            windowWorkspaces = winWs
            recomputeOccupied(winWs, workspaces, windowByWorkspace)
        } else if (event.WindowOpenedOrChanged) {
            const w = event.WindowOpenedOrChanged.window
            const title = w.title || w.app_id || ""
            if (windowTitles[w.id] !== title) {
                windowTitles = Object.assign({}, windowTitles, { [w.id]: title })
            }
            if (windowWorkspaces[w.id] !== w.workspace_id) {
                const nextWinWs = Object.assign({}, windowWorkspaces, { [w.id]: w.workspace_id })
                windowWorkspaces = nextWinWs
                recomputeOccupied(nextWinWs, workspaces, windowByWorkspace)
            }
        } else if (event.WindowClosed) {
            const id = event.WindowClosed.id
            if (id in windowTitles) {
                const titles = Object.assign({}, windowTitles)
                delete titles[id]
                windowTitles = titles
            }
            if (id in windowWorkspaces) {
                const nextWinWs = Object.assign({}, windowWorkspaces)
                delete nextWinWs[id]
                windowWorkspaces = nextWinWs
                recomputeOccupied(nextWinWs, workspaces, windowByWorkspace)
            }
        } else if (event.KeyboardLayoutsChanged) {
            const kb = event.KeyboardLayoutsChanged.keyboard_layouts
            if (kb) {
                keyboardLayouts = kb.names ?? []
                keyboardLayoutIndex = kb.current_idx ?? 0
            }
        } else if (event.KeyboardLayoutSwitched) {
            keyboardLayoutIndex = event.KeyboardLayoutSwitched.idx ?? 0
        } else if (event.OverviewOpenedOrClosed) {
            overviewOpen = !!event.OverviewOpenedOrClosed.is_open
        }
    }

    Socket {
        id: events
        path: Quickshell.env("NIRI_SOCKET") ?? ""
        connected: path.length > 0
        onConnectionStateChanged: {
            if (connected) {
                write('"EventStream"\n')
                flush()
            }
        }
        parser: SplitParser {
            onRead: line => {
                try {
                    state.update(JSON.parse(line))
                } catch (err) {
                    console.warn("Niri event parse error:", err)
                }
            }
        }
    }

    Socket {
        id: commands
        path: events.path
        connected: path.length > 0
        parser: SplitParser {
            onRead: line => {
                try {
                    const reply = JSON.parse(line)
                    if (reply && reply.Err) console.warn("Niri IPC error:", reply.Err)
                } catch (err) {
                    console.warn("Niri reply parse error:", err)
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: events.path.length > 0 && (!events.connected || !commands.connected)
        repeat: true
        onTriggered: {
            if (!events.connected) events.connected = true
            if (!commands.connected) commands.connected = true
        }
    }
}
