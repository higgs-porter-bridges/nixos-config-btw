import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "../components"

PanelWindow {
    id: launcher

    property bool open: false
    property bool browseAll: false
    property var frecency: ({})
    property var shellHistory: []
    property var brokenIcons: ({})
    property string expandedAppId: ""
    property int focusedActionIndex: -1

    // Prevent stationary pointer from stealing selection during keyboard navigation
    property bool pointerArmed: false
    property real lastPointerX: -1
    property real lastPointerY: -1

    function disarmPointer() {
        pointerArmed = false
        lastPointerX = -1
        lastPointerY = -1
    }

    function markBrokenIcon(iconName) {
        if (!iconName || brokenIcons[iconName]) return
        brokenIcons = Object.assign({}, brokenIcons, { [iconName]: true })
    }

    function colorHex(c) {
        const ch = v => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0")
        return "#" + ch(c.r) + ch(c.g) + ch(c.b)
    }

    function escapeHtml(s) {
        return String(s ?? "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
    }

    function highlightText(text, tokens, accentHex) {
        if (!text) return ""
        if (!tokens || tokens.length === 0) return escapeHtml(text)
        const lower = text.toLowerCase()
        const marks = new Array(text.length)
        let any = false

        for (const tok of tokens) {
            if (!tok) continue
            const idx = lower.indexOf(tok)
            if (idx >= 0) {
                for (let i = idx; i < idx + tok.length && i < text.length; i++) {
                    marks[i] = true
                    any = true
                }
            } else {
                const positions = []
                let pi = 0
                for (let ti = 0; ti < lower.length && pi < tok.length; ti++) {
                    if (lower.charAt(ti) === tok.charAt(pi)) {
                        positions.push(ti)
                        pi++
                    }
                }
                if (pi === tok.length) {
                    for (const pos of positions) {
                        marks[pos] = true
                        any = true
                    }
                }
            }
        }

        if (!any) return escapeHtml(text)

        let out = ""
        let i = 0
        while (i < text.length) {
            const hl = !!marks[i]
            let j = i + 1
            while (j < text.length && !!marks[j] === hl) j++
            const chunk = escapeHtml(text.slice(i, j))
            out += hl ? ('<font color="' + accentHex + '"><b>' + chunk + '</b></font>') : chunk
            i = j
        }
        return out
    }

    readonly property string accentHex: colorHex(Theme.accent)
    readonly property string terminalBin: Quickshell.env("TERMINAL") || "ghostty"
    readonly property string rawQuery: search.text.trim()
    readonly property bool isShellMode: rawQuery.startsWith(">")
    readonly property string shellCommand: isShellMode ? rawQuery.slice(1).trim() : ""
    readonly property string query: isShellMode ? shellCommand.toLowerCase() : rawQuery.toLowerCase()
    readonly property var queryTokens: query.length > 0 ? query.split(/\s+/).filter(t => t.length > 0) : []
    readonly property bool showResults: rawQuery.length > 0 || browseAll

    readonly property var currentMatch: (list.currentIndex >= 0 && list.currentIndex < matches.length)
        ? matches[list.currentIndex]
        : null

    function openOn(output) {
        if (!output) return
        screen = output
        browseAll = false
        expandedAppId = ""
        focusedActionIndex = -1
        disarmPointer()
        search.clear()
        open = true
        search.forceActiveFocus()
    }

    function close() {
        open = false
        collapseActions()
    }

    function collapseActions() {
        expandedAppId = ""
        focusedActionIndex = -1
    }

    function toggleExpandedActions(app, rowIndex) {
        if (!app || !app.actions || app.actions.length === 0) return
        if (rowIndex !== undefined && rowIndex >= 0) list.currentIndex = rowIndex
        if (expandedAppId === app.id) {
            collapseActions()
        } else {
            expandedAppId = app.id
            focusedActionIndex = 0
            Qt.callLater(() => list.positionViewAtIndex(list.currentIndex, ListView.Contain))
        }
    }

    function moveExpandedAction(delta) {
        const cur = currentMatch
        if (!cur || cur.kind !== "app" || cur.app.id !== expandedAppId) return false
        const actions = cur.app.actions
        if (!actions || actions.length === 0) return false
        const curIdx = focusedActionIndex < 0 ? 0 : focusedActionIndex
        focusedActionIndex = (curIdx + delta + actions.length) % actions.length
        return true
    }

    function recordLaunch(appId) {
        if (!appId) return
        const nowSec = Math.floor(Date.now() / 1000)
        const prev = frecency[appId] || { count: 0, last: 0 }
        const next = Object.assign({}, frecency, {
            [appId]: { count: (prev.count || 0) + 1, last: nowSec }
        })
        frecency = next
        frecencyFile.setText(JSON.stringify(next))
    }

    function recordShellCommand(cmd) {
        const trimmed = (cmd || "").trim()
        if (!trimmed) return
        const next = [trimmed, ...shellHistory.filter(c => c !== trimmed)].slice(0, 20)
        shellHistory = next
        shellHistoryFile.setText(JSON.stringify(next))
    }

    function frecencyBoost(appId, nowSec) {
        const entry = frecency[appId]
        if (!entry || !entry.count) return 0
        const ageDays = Math.max(0, (nowSec - (entry.last || 0)) / 86400)
        const decay = 1 / (1 + ageDays / 14)
        return Math.min(45, Math.log(entry.count + 1) * 18 * decay)
    }

    function fuzzyScore(text, pattern) {
        if (!pattern) return 1
        if (!text) return 0
        const t = text.toLowerCase()
        if (t === pattern) return 120
        if (t.startsWith(pattern)) return 100 - Math.min(20, t.length - pattern.length) * 0.5
        const idx = t.indexOf(pattern)
        if (idx >= 0) {
            const boundary = idx === 0 || /[\s\-_.]/.test(t.charAt(idx - 1))
            return (boundary ? 82 : 64) - Math.min(20, idx) * 0.5
        }
        // Ordered subsequence match
        let pi = 0
        let streak = 0
        let score = 0
        for (let ti = 0; ti < t.length && pi < pattern.length; ti++) {
            if (t.charAt(ti) === pattern.charAt(pi)) {
                const boundary = ti === 0 || /[\s\-_.]/.test(t.charAt(ti - 1))
                score += boundary ? 10 : 4 + streak * 3
                streak++
                pi++
            } else {
                streak = 0
            }
        }
        return pi === pattern.length ? Math.min(58, score) : 0
    }

    function appTokenScore(app, token) {
        const nameScore = fuzzyScore(app.name, token) * 1.4
        const genericScore = fuzzyScore(app.genericName, token) * 0.9
        const commentScore = fuzzyScore(app.comment, token) * 0.75
        const idScore = fuzzyScore(app.id, token) * 0.8
        let kwScore = 0
        if (app.keywords) {
            for (const kw of app.keywords) {
                kwScore = Math.max(kwScore, fuzzyScore(kw, token) * 0.85)
            }
        }
        return Math.max(nameScore, genericScore, commentScore, idScore, kwScore)
    }

    readonly property var calcResult: {
        if (!open || isShellMode || rawQuery.length === 0) return null
        let expr = rawQuery
        const explicit = expr.startsWith("=")
        if (explicit) expr = expr.slice(1).trim()
        if (!expr) return null
        // Require at least one operator unless prefixed with '='
        if (!explicit && !/[+\-*/%^()]/.test(expr)) return null
        if (!/^[0-9+\-*/().%\s^]+$/.test(expr)) return null
        if (!/[0-9]/.test(expr)) return null
        try {
            const safe = expr.replace(/\^/g, "**")
            const val = Function('"use strict"; return (' + safe + ')')()
            if (typeof val !== "number" || !isFinite(val)) return null
            const formatted = Number.isInteger(val) ? String(val) : String(Math.round(val * 1e8) / 1e8)
            return { expression: expr, value: formatted }
        } catch (e) {
            return null
        }
    }

    readonly property var matches: {
        if (!open || !showResults) return []

        // Shell command mode ('> ...')
        if (isShellMode) {
            const items = []
            const cmd = shellCommand
            if (cmd.length > 0) {
                items.push({
                    kind: "shell",
                    command: cmd,
                    terminal: false,
                    fromHistory: false,
                    title: cmd,
                    subtitle: "Run shell command · Shift+↵ in " + terminalBin
                })
                items.push({
                    kind: "shell",
                    command: cmd,
                    terminal: true,
                    fromHistory: false,
                    title: cmd,
                    subtitle: "Run in " + terminalBin + " terminal"
                })
            }

            const q = cmd.toLowerCase()
            for (const hist of shellHistory) {
                if (!hist || hist === cmd) continue
                if (q.length > 0 && fuzzyScore(hist, q) <= 0) continue
                items.push({
                    kind: "shell",
                    command: hist,
                    terminal: false,
                    fromHistory: true,
                    title: hist,
                    subtitle: "Recent command · Shift+↵ in " + terminalBin
                })
            }
            return items
        }

        const list = []
        if (calcResult) {
            list.push({ kind: "calc", expression: calcResult.expression, value: calcResult.value })
        }

        const q = query
        const tokens = queryTokens
        const nowSec = Date.now() / 1000
        const scored = []

        for (const app of DesktopEntries.applications.values) {
            if (!app || app.noDisplay) continue
            let score = 0
            if (tokens.length === 0) {
                score = 10 + frecencyBoost(app.id, nowSec)
            } else {
                let tokenSum = 0
                let matchedAll = true
                for (const tok of tokens) {
                    const s = appTokenScore(app, tok)
                    if (s <= 0) {
                        matchedAll = false
                        break
                    }
                    tokenSum += s
                }
                if (!matchedAll) continue
                const avg = tokenSum / tokens.length
                const fullBonus = tokens.length > 1 ? fuzzyScore(app.name, q) * 0.35 : 0
                score = avg + fullBonus + frecencyBoost(app.id, nowSec)
            }
            scored.push({ kind: "app", app: app, score: score })
        }

        scored.sort((a, b) => (b.score - a.score) || a.app.name.localeCompare(b.app.name))
        return list.concat(scored)
    }

    function launchShell(command, inTerminal) {
        const cmd = (command || "").trim()
        if (!cmd) return
        recordShellCommand(cmd)
        close()
        if (inTerminal) {
            Quickshell.execDetached({
                command: [terminalBin, "-e", "sh", "-lc", cmd]
            })
        } else {
            Quickshell.execDetached({
                command: ["sh", "-lc", cmd]
            })
        }
    }

    function launchItem(item, shiftHeld) {
        if (!item) return
        if (item.kind === "shell") {
            launchShell(item.command, !!shiftHeld || !!item.terminal)
            return
        }
        if (item.kind === "calc") {
            Quickshell.clipboardText = item.value
            close()
            return
        }
        const app = item.app
        if (!app) return
        if (expandedAppId === app.id && focusedActionIndex >= 0 && app.actions && focusedActionIndex < app.actions.length) {
            launchAction(app, app.actions[focusedActionIndex])
            return
        }
        recordLaunch(app.id)
        close()
        if (app.runInTerminal) {
            const spec = { command: [terminalBin, "-e", ...app.command] }
            if (app.workingDirectory) spec.workingDirectory = app.workingDirectory
            Quickshell.execDetached(spec)
        } else {
            app.execute()
        }
    }

    function launchAction(app, action) {
        if (!action) return
        if (app) recordLaunch(app.id)
        close()
        action.execute()
    }

    function moveSelection(delta) {
        disarmPointer()
        collapseActions()
        if (!showResults) {
            if (delta > 0) browseAll = true
            return
        }
        if (list.count <= 0) return
        list.currentIndex = (list.currentIndex + delta + list.count) % list.count
        list.positionViewAtIndex(list.currentIndex, ListView.Contain)
    }

    FileView {
        id: frecencyFile
        path: Quickshell.statePath("launcher-frecency.json")
        preload: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (parsed && typeof parsed === "object") launcher.frecency = parsed
            } catch (err) {
                launcher.frecency = ({})
            }
        }
    }

    FileView {
        id: shellHistoryFile
        path: Quickshell.statePath("launcher-shell-history.json")
        preload: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (Array.isArray(parsed)) launcher.shellHistory = parsed.filter(x => typeof x === "string")
            } catch (err) {
                launcher.shellHistory = []
            }
        }
    }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-app-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    // Subtle backdrop scrim matching PowerMenu
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg0, 0.24)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!card.contains(mapToItem(card, mouse.x, mouse.y))) launcher.close()
        }
    }

    Item {
        id: cardWrap
        readonly property real baseY: Math.max(8, Math.min(launcher.height * 0.24, (launcher.height - card.fieldHeight) / 2))
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(640, launcher.width - 32)
        y: baseY
        height: card.height

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 28
            offset.y: 10
            color: Theme.shadowColor
        }

        PanelSurface {
            id: card
            readonly property int fieldHeight: 60
            readonly property int rowHeight: 50
            readonly property int listPad: 8
            readonly property int footerHeight: 32
            width: parent.width
            height: fieldHeight + (launcher.showResults
                ? 1 + listPad + (list.count > 0 ? list.height : empty.height) + listPad + 1 + footerHeight
                : 0)
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            // Leading mode icon
            SymbolIcon {
                id: searchIcon
                x: 18
                width: 24
                height: card.fieldHeight
                size: 22
                name: launcher.isShellMode ? "terminal"
                    : launcher.calcResult ? "calculate"
                    : "search"
                color: (launcher.isShellMode || launcher.calcResult) ? Theme.accent : Theme.secondary
            }

            TextField {
                id: search
                anchors { left: searchIcon.right; leftMargin: 12; right: trailingButton.left; rightMargin: 8 }
                height: card.fieldHeight
                padding: 0
                background: null
                placeholderText: "Search apps, calculate, or > run…"
                Accessible.name: placeholderText
                font.family: Theme.fontSans
                font.pixelSize: 20
                color: Theme.foreground
                placeholderTextColor: Theme.secondary
                selectionColor: Theme.accent
                selectedTextColor: Theme.background
                onTextEdited: {
                    launcher.browseAll = false
                    launcher.collapseActions()
                    launcher.disarmPointer()
                }
                Keys.onEscapePressed: {
                    if (launcher.expandedAppId.length > 0) launcher.collapseActions()
                    else launcher.close()
                }
                Keys.onDownPressed: launcher.moveSelection(1)
                Keys.onUpPressed: launcher.moveSelection(-1)
                Keys.onLeftPressed: event => {
                    if (launcher.expandedAppId.length > 0 && launcher.moveExpandedAction(-1)) {
                        event.accepted = true
                    } else {
                        event.accepted = false
                    }
                }
                Keys.onRightPressed: event => {
                    if (launcher.expandedAppId.length > 0 && launcher.moveExpandedAction(1)) {
                        event.accepted = true
                    } else {
                        event.accepted = false
                    }
                }
                Keys.onTabPressed: {
                    if (launcher.expandedAppId.length > 0 && launcher.moveExpandedAction(1)) return
                    if (launcher.matches.length === 1 && launcher.matches[0].kind === "calc") {
                        search.text = launcher.matches[0].value
                        search.cursorPosition = search.text.length
                        return
                    }
                    launcher.moveSelection(1)
                }
                Keys.onBacktabPressed: {
                    if (launcher.expandedAppId.length > 0 && launcher.moveExpandedAction(-1)) return
                    launcher.moveSelection(-1)
                }
                Keys.onPressed: event => {
                    const ctrl = !!(event.modifiers & Qt.ControlModifier)
                    const shift = !!(event.modifiers & Qt.ShiftModifier)
                    const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter

                    if (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N)) {
                        launcher.moveSelection(1)
                        event.accepted = true
                    } else if (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
                        launcher.moveSelection(-1)
                        event.accepted = true
                    } else if (ctrl && isEnter) {
                        const cur = launcher.currentMatch
                        if (cur && cur.kind === "app" && cur.app.actions && cur.app.actions.length > 0) {
                            launcher.toggleExpandedActions(cur.app, list.currentIndex)
                            event.accepted = true
                        }
                    } else if (shift && isEnter) {
                        const cur = launcher.currentMatch
                        if (cur && cur.kind === "shell") {
                            launcher.launchItem(cur, true)
                            event.accepted = true
                        }
                    }
                }
                onAccepted: launcher.launchItem(launcher.currentMatch, false)
            }

            // Trailing clear (when typing) or browse toggle (when empty)
            Item {
                id: trailingButton
                anchors { right: parent.right; rightMargin: 12; verticalCenter: search.verticalCenter }
                width: 30
                height: 30

                GlassButton {
                    anchors.centerIn: parent
                    compact: true
                    pillHeight: 28
                    symbol: launcher.rawQuery.length > 0
                        ? "close"
                        : (launcher.browseAll ? "expand_less" : "expand_more")
                    accessibleName: launcher.rawQuery.length > 0
                        ? "Clear search"
                        : (launcher.browseAll ? "Hide applications" : "Browse applications")
                    onActivated: {
                        if (launcher.rawQuery.length > 0) {
                            search.clear()
                            launcher.collapseActions()
                            search.forceActiveFocus()
                        } else {
                            launcher.browseAll = !launcher.browseAll
                            search.forceActiveFocus()
                        }
                    }
                }
            }

            Rectangle {
                visible: launcher.showResults
                x: 1
                y: card.fieldHeight
                width: parent.width - 2
                height: 1
                color: Theme.glassSubtleBorder
            }

            // Results container (exact integer row height cap + thin scrollbar + edge fades)
            Item {
                id: listContainer
                visible: launcher.showResults && list.count > 0
                clip: true
                x: 8
                y: card.fieldHeight + 1 + card.listPad
                width: parent.width - 16
                height: Math.max(0, Math.min(list.height, card.height - y - card.listPad - 1 - card.footerHeight))

                ListView {
                    id: list
                    readonly property int maxVisibleRows: 6
                    readonly property int rowStride: card.rowHeight + spacing
                    readonly property int availableRows: Math.max(
                        1,
                        Math.min(
                            maxVisibleRows,
                            Math.floor((launcher.height - cardWrap.baseY - card.fieldHeight - card.footerHeight - card.listPad * 2 - 34) / rowStride)
                        )
                    )
                    readonly property int maxListHeight: availableRows * rowStride - spacing
                    readonly property bool hasScrollbar: contentHeight > height + 1

                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    height: Math.max(0, Math.min(contentHeight, maxListHeight))
                    model: launcher.matches
                    clip: true
                    spacing: 2
                    keyNavigationWraps: true
                    boundsBehavior: Flickable.StopAtBounds
                    onModelChanged: {
                        currentIndex = launcher.matches.length ? 0 : -1
                        positionViewAtBeginning()
                    }

                    ScrollBar.vertical: ScrollBar {
                        id: vScroll
                        policy: list.hasScrollbar ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        width: 4
                        padding: 0
                        contentItem: Rectangle {
                            implicitWidth: 4
                            radius: 2
                            color: vScroll.pressed ? Theme.accent
                                 : vScroll.hovered ? Qt.alpha(Theme.fg0, 0.42)
                                 : Qt.alpha(Theme.fg0, 0.22)
                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                        }
                        background: Item {}
                    }

                    delegate: Rectangle {
                        id: result
                        required property var modelData
                        required property int index
                        readonly property bool isCalc: modelData.kind === "calc"
                        readonly property bool isShell: modelData.kind === "shell"
                        readonly property var app: (isCalc || isShell) ? null : modelData.app
                        readonly property bool selected: ListView.isCurrentItem
                        readonly property bool hasActions: !isCalc && !isShell && !!app?.actions && app.actions.length > 0
                        readonly property bool actionsExpanded: hasActions && launcher.expandedAppId === app.id

                        width: ListView.view.width - (list.hasScrollbar ? 8 : 0)
                        height: card.rowHeight + (actionsExpanded ? actionsFlow.implicitHeight + 10 : 0)
                        radius: Theme.radiusMd - 2
                        color: selected ? Qt.alpha(Theme.accent, 0.18)
                             : rowHover.hovered ? Qt.alpha(Theme.fg0, 0.07)
                             : "transparent"
                        border.width: 1
                        border.color: selected ? Qt.alpha(Theme.accent, 0.38) : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                        Behavior on height {
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        onHeightChanged: {
                            if (actionsExpanded && selected) {
                                list.positionViewAtIndex(index, ListView.Contain)
                            }
                        }

                        Accessible.role: Accessible.ListItem
                        Accessible.name: isCalc ? ("Result " + modelData.value)
                                       : isShell ? ("Run " + modelData.title)
                                       : app.name
                        Accessible.selected: selected
                        Accessible.onPressAction: launcher.launchItem(modelData, false)

                        Item {
                            id: mainRow
                            anchors { top: parent.top; left: parent.left; right: parent.right }
                            height: card.rowHeight

                            // Crisp left accent indicator on active row
                            Rectangle {
                                anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                                width: 3
                                height: 22
                                radius: 1.5
                                color: Theme.accent
                                opacity: result.selected ? 1 : 0
                                Behavior on opacity {
                                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: mouse => {
                                    if (launcher.expandedAppId.length > 0) return
                                    const pt = mapToItem(list, mouse.x, mouse.y)
                                    if (!launcher.pointerArmed) {
                                        launcher.lastPointerX = pt.x
                                        launcher.lastPointerY = pt.y
                                        launcher.pointerArmed = true
                                        return
                                    }
                                    if (Math.hypot(pt.x - launcher.lastPointerX, pt.y - launcher.lastPointerY) > 2) {
                                        launcher.lastPointerX = pt.x
                                        launcher.lastPointerY = pt.y
                                        list.currentIndex = result.index
                                    }
                                }
                                onClicked: mouse => {
                                    launcher.launchItem(result.modelData, !!(mouse.modifiers & Qt.ShiftModifier))
                                }
                            }

                            // Subtle backing tile + HiDPI app/mode icon
                            Rectangle {
                                id: iconWrap
                                anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                                width: 34
                                height: 34
                                radius: 9
                                color: (result.isCalc || result.isShell)
                                    ? Qt.alpha(Theme.accent, 0.18)
                                    : Qt.alpha(Theme.fg0, 0.06)
                                border.width: 1
                                border.color: (result.isCalc || result.isShell)
                                    ? Qt.alpha(Theme.accent, 0.34)
                                    : Qt.alpha(Theme.fg0, 0.08)

                                Image {
                                    id: icon
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 26
                                    visible: !result.isCalc && !result.isShell
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                    readonly property int dprSize: Math.max(48, Math.ceil(width * (Screen.devicePixelRatio || 1)))
                                    sourceSize: Qt.size(dprSize, dprSize)
                                    readonly property string appIcon: result.app?.icon ?? ""
                                    source: {
                                        if (!appIcon || launcher.brokenIcons[appIcon]) return ""
                                        return appIcon.startsWith("/")
                                            ? "file://" + appIcon
                                            : Quickshell.iconPath(appIcon, true)
                                    }
                                    onStatusChanged: {
                                        if (status === Image.Error && appIcon) {
                                            launcher.markBrokenIcon(appIcon)
                                        }
                                    }
                                    fillMode: Image.PreserveAspectFit
                                }

                                SymbolIcon {
                                    anchors.centerIn: parent
                                    visible: result.isCalc || result.isShell
                                    size: 18
                                    name: result.isCalc ? "calculate"
                                        : result.modelData.terminal ? "open_in_new"
                                        : result.modelData.fromHistory ? "history"
                                        : "terminal"
                                    color: Theme.accent
                                }

                                BarText {
                                    anchors.centerIn: parent
                                    visible: !result.isCalc && !result.isShell && icon.status !== Image.Ready
                                    font.family: Theme.fontSans
                                    font.pixelSize: 14
                                    text: result.app?.name?.charAt(0).toUpperCase() || "•"
                                    color: Theme.accent
                                }
                            }

                            Column {
                                anchors {
                                    left: iconWrap.right
                                    leftMargin: 12
                                    right: rightControls.left
                                    rightMargin: 10
                                    verticalCenter: parent.verticalCenter
                                }
                                spacing: 1

                                Text {
                                    width: parent.width
                                    font.family: result.isShell ? Theme.fontMono : Theme.fontSans
                                    font.pixelSize: result.isShell ? 13 : 14
                                    font.weight: Font.DemiBold
                                    color: result.isCalc ? Theme.accent : Theme.foreground
                                    verticalAlignment: Text.AlignVCenter
                                    maximumLineCount: 1
                                    elide: Text.ElideRight
                                    textFormat: (!result.isCalc && launcher.queryTokens.length > 0)
                                        ? Text.StyledText
                                        : Text.PlainText
                                    text: {
                                        if (result.isCalc) return "= " + result.modelData.value
                                        if (result.isShell) {
                                            return launcher.queryTokens.length > 0
                                                ? launcher.highlightText(result.modelData.title, launcher.queryTokens, launcher.accentHex)
                                                : result.modelData.title
                                        }
                                        return launcher.queryTokens.length > 0
                                            ? launcher.highlightText(result.app.name, launcher.queryTokens, launcher.accentHex)
                                            : result.app.name
                                    }
                                }

                                BarText {
                                    width: parent.width
                                    readonly property string rawSubtitle: {
                                        if (result.isCalc) return result.modelData.expression + " · Press Enter to copy"
                                        if (result.isShell) return result.modelData.subtitle
                                        const primary = result.app?.genericName || ""
                                        if (primary && primary !== result.app.name) return primary
                                        const fallback = result.app?.comment || ""
                                        if (fallback && fallback !== result.app.name) return fallback
                                        return ""
                                    }
                                    visible: rawSubtitle.length > 0
                                    text: rawSubtitle
                                    color: Theme.secondary
                                    font.pixelSize: 11
                                    font.weight: Font.Normal
                                }
                            }

                            Row {
                                id: rightControls
                                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 6

                                GlassButton {
                                    visible: result.hasActions && (result.selected || rowHover.hovered || result.actionsExpanded)
                                    anchors.verticalCenter: parent.verticalCenter
                                    compact: true
                                    pillHeight: 24
                                    active: result.actionsExpanded
                                    symbol: result.actionsExpanded ? "expand_less" : "more_horiz"
                                    accessibleName: "Application actions"
                                    onActivated: {
                                        launcher.toggleExpandedActions(result.app, result.index)
                                        search.forceActiveFocus()
                                    }
                                }

                                SymbolIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: result.selected && !result.actionsExpanded
                                    size: 17
                                    name: "keyboard_return"
                                    color: Theme.accent
                                    Accessible.ignored: true
                                }
                            }
                        }

                        // Expandable Desktop Entry Actions (keyboard & mouse navigable)
                        Flow {
                            id: actionsFlow
                            visible: result.actionsExpanded
                            anchors {
                                top: mainRow.bottom
                                left: parent.left
                                right: parent.right
                                leftMargin: 59
                                rightMargin: 12
                            }
                            spacing: 6

                            Repeater {
                                model: result.actionsExpanded ? (result.app?.actions ?? []) : []
                                delegate: GlassButton {
                                    required property var modelData
                                    required property int index
                                    pillHeight: 24
                                    active: result.actionsExpanded && index === launcher.focusedActionIndex
                                    label: modelData.name || modelData.id
                                    onActivated: launcher.launchAction(result.app, modelData)
                                }
                            }
                        }

                        HoverHandler { id: rowHover }
                    }
                }

                // Subtle top scroll fade
                Rectangle {
                    anchors { top: parent.top; left: parent.left; right: parent.right; rightMargin: list.hasScrollbar ? 8 : 0 }
                    height: 14
                    visible: list.hasScrollbar && !list.atYBeginning
                    enabled: false
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.background, 0.72) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // Subtle bottom scroll fade
                Rectangle {
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; rightMargin: list.hasScrollbar ? 8 : 0 }
                    height: 14
                    visible: list.hasScrollbar && !list.atYEnd
                    enabled: false
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.background, 0.72) }
                    }
                }
            }

            BarText {
                id: empty
                visible: launcher.showResults && !list.count
                anchors.horizontalCenter: parent.horizontalCenter
                y: card.fieldHeight + 1 + card.listPad
                height: card.rowHeight
                font.weight: Font.Normal
                color: Theme.secondary
                text: launcher.isShellMode
                    ? ("Type a command to run · Shift+↵ in " + launcher.terminalBin)
                    : "No matching applications"
            }

            // Footer divider + contextual shortcut bar
            Rectangle {
                visible: launcher.showResults
                x: 1
                y: card.height - card.footerHeight - 1
                width: parent.width - 2
                height: 1
                color: Theme.glassSubtleBorder
            }

            RowLayout {
                visible: launcher.showResults
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    leftMargin: 16
                    rightMargin: 16
                }
                height: card.footerHeight
                spacing: 12

                BarText {
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.muted
                    text: {
                        if (launcher.isShellMode) {
                            if (launcher.shellCommand.length === 0) {
                                return list.count > 0
                                    ? (list.count + (list.count === 1 ? " recent command" : " recent commands"))
                                    : "Shell mode"
                            }
                            return "Shell mode"
                        }
                        if (launcher.calcResult && list.count === 1) return "Calculator"
                        return list.count + (list.count === 1 ? " app" : " apps")
                    }
                }

                Item { Layout.fillWidth: true }

                BarText {
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.muted
                    text: {
                        const cur = launcher.currentMatch
                        if (launcher.expandedAppId.length > 0) return "←→ Action · ↵ Run · Esc Back"
                        if (!cur) return "Esc Close"
                        if (cur.kind === "shell") return "↵ Run · Shift+↵ Terminal · Esc Close"
                        if (cur.kind === "calc") return "↵ Copy · Tab Chain · Esc Close"
                        if (cur.app?.actions && cur.app.actions.length > 0) return "↵ Open · Ctrl+↵ Actions · Esc Close"
                        return "↵ Open · ↑↓ Navigate · Esc Close"
                    }
                }
            }
        }
    }
}
