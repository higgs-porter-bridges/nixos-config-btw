import QtQuick
import QtQuick.Controls
import QtQuick.Effects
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
    property var brokenIcons: ({})
    property string expandedAppId: ""

    function markBrokenIcon(iconName) {
        if (!iconName || brokenIcons[iconName]) return
        brokenIcons = Object.assign({}, brokenIcons, { [iconName]: true })
    }

    readonly property string rawQuery: search.text.trim()
    readonly property string query: rawQuery.toLowerCase()
    readonly property bool showResults: query.length > 0 || browseAll

    property real animProgress: open ? 1 : 0
    Behavior on animProgress {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    function openOn(output) {
        if (!output) return
        screen = output
        browseAll = false
        expandedAppId = ""
        search.clear()
        open = true
        search.forceActiveFocus()
    }

    function close() {
        open = false
        expandedAppId = ""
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

    function frecencyBoost(appId) {
        const entry = frecency[appId]
        if (!entry || !entry.count) return 0
        const ageDays = Math.max(0, (Date.now() / 1000 - (entry.last || 0)) / 86400)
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

    readonly property var calcResult: {
        if (!open || rawQuery.length === 0) return null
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
        const list = []
        if (calcResult) {
            list.push({ kind: "calc", expression: calcResult.expression, value: calcResult.value })
        }

        const q = query
        const scored = []
        for (const app of DesktopEntries.applications.values) {
            if (!app || app.noDisplay) continue
            let score = 0
            if (q.length === 0) {
                score = 10 + frecencyBoost(app.id)
            } else {
                const nameScore = fuzzyScore(app.name, q) * 1.4
                const genericScore = fuzzyScore(app.genericName, q) * 0.9
                const idScore = fuzzyScore(app.id, q) * 0.8
                let kwScore = 0
                if (app.keywords) {
                    for (const kw of app.keywords) {
                        kwScore = Math.max(kwScore, fuzzyScore(kw, q) * 0.85)
                    }
                }
                const best = Math.max(nameScore, genericScore, idScore, kwScore)
                if (best <= 0) continue
                score = best + frecencyBoost(app.id)
            }
            scored.push({ kind: "app", app: app, score: score })
        }

        scored.sort((a, b) => (b.score - a.score) || a.app.name.localeCompare(b.app.name))
        return list.concat(scored)
    }

    function launchItem(item) {
        if (!item) return
        if (item.kind === "calc") {
            Quickshell.clipboardText = item.value
            close()
            return
        }
        const app = item.app
        if (!app) return
        recordLaunch(app.id)
        close()
        if (app.runInTerminal) {
            Quickshell.execDetached({
                command: ["ghostty", "-e", ...app.command],
                workingDirectory: app.workingDirectory
            })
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

    visible: open || animProgress > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-app-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!card.contains(mapToItem(card, mouse.x, mouse.y))) launcher.close()
        }
    }

    Item {
        id: cardWrap
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(640, launcher.width - 32)
        y: Math.max(8, Math.min(launcher.height * 0.28, (launcher.height - card.fieldHeight) / 2))
        height: card.height
        opacity: launcher.animProgress

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 28
            offset.y: 8
            color: Theme.shadowColor
        }

        PanelSurface {
            id: card
            readonly property int fieldHeight: 62
            readonly property int rowHeight: 48
            width: parent.width
            height: fieldHeight + (launcher.showResults ? 16 + (list.count ? list.height : empty.height) : 0)
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            BarText {
                id: searchIcon
                x: 20
                height: card.fieldHeight
                text: launcher.calcResult ? "󰃬" : ""
                font.family: Theme.fontIcon
                font.pixelSize: 22
                font.weight: Font.Normal
                color: launcher.calcResult ? Theme.accent : Theme.secondary

                Behavior on color {
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }

            TextField {
                id: search
                anchors { left: searchIcon.right; leftMargin: 14; right: browse.left; rightMargin: 10 }
                height: card.fieldHeight
                padding: 0
                background: null
                placeholderText: "Search applications or calculate…"
                Accessible.name: placeholderText
                font.family: Theme.fontSans
                font.pixelSize: 21
                color: Theme.foreground
                placeholderTextColor: Theme.secondary
                selectionColor: Theme.accent
                selectedTextColor: Theme.background
                onTextEdited: {
                    launcher.browseAll = false
                    launcher.expandedAppId = ""
                }
                Keys.onEscapePressed: {
                    if (launcher.expandedAppId.length > 0) launcher.expandedAppId = ""
                    else launcher.close()
                }
                Keys.onDownPressed: launcher.moveSelection(1)
                Keys.onUpPressed: launcher.moveSelection(-1)
                Keys.onTabPressed: launcher.moveSelection(1)
                Keys.onBacktabPressed: launcher.moveSelection(-1)
                Keys.onPressed: event => {
                    if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_J || event.key === Qt.Key_N)) {
                        launcher.moveSelection(1)
                        event.accepted = true
                    } else if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
                        launcher.moveSelection(-1)
                        event.accepted = true
                    } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Return) {
                        const cur = launcher.matches[list.currentIndex]
                        if (cur && cur.kind === "app" && cur.app.actions && cur.app.actions.length > 0) {
                            launcher.expandedAppId = launcher.expandedAppId === cur.app.id ? "" : cur.app.id
                            event.accepted = true
                        }
                    }
                }
                onAccepted: launcher.launchItem(launcher.matches[list.currentIndex])
            }

            BarText {
                id: browse
                anchors { right: parent.right; rightMargin: 14 }
                width: 32
                height: card.fieldHeight
                visible: launcher.query.length === 0
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.fontIcon
                font.weight: Font.Normal
                color: browseHover.hovered ? Theme.foreground : Theme.secondary
                text: launcher.browseAll ? "" : ""
                Accessible.role: Accessible.Button
                Accessible.name: launcher.browseAll ? "Hide applications" : "Browse applications"
                Accessible.onPressAction: launcher.browseAll = !launcher.browseAll

                HoverHandler { id: browseHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: launcher.browseAll = !launcher.browseAll }
            }

            Rectangle {
                visible: launcher.showResults
                x: 1
                y: card.fieldHeight
                width: parent.width - 2
                height: 1
                color: Theme.glassSubtleBorder
            }

            ListView {
                id: list
                x: 8
                y: card.fieldHeight + 8
                width: parent.width - 16
                height: Math.max(0, Math.min(contentHeight, Math.min(6 * card.rowHeight + 40, launcher.height - cardWrap.y - y - 24)))
                model: launcher.matches
                clip: true
                spacing: 2
                keyNavigationWraps: true
                boundsBehavior: Flickable.StopAtBounds
                onModelChanged: {
                    currentIndex = launcher.matches.length ? 0 : -1
                    positionViewAtBeginning()
                }

                delegate: Rectangle {
                    id: result
                    required property var modelData
                    required property int index
                    readonly property bool isCalc: modelData.kind === "calc"
                    readonly property var app: isCalc ? null : modelData.app
                    readonly property bool selected: ListView.isCurrentItem
                    readonly property bool hasActions: !isCalc && !!app?.actions && app.actions.length > 0
                    readonly property bool actionsExpanded: hasActions && launcher.expandedAppId === app.id

                    width: ListView.view.width
                    height: card.rowHeight + (actionsExpanded ? actionsFlow.implicitHeight + 10 : 0)
                    radius: Theme.radiusMd - 2
                    color: selected ? Qt.alpha(Theme.accent, 0.22)
                         : rowHover.hovered ? Qt.alpha(Theme.fg0, 0.08)
                         : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on height {
                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    Accessible.role: Accessible.ListItem
                    Accessible.name: isCalc ? ("Result " + modelData.value) : app.name
                    Accessible.selected: selected
                    Accessible.onPressAction: launcher.launchItem(modelData)

                    Item {
                        id: mainRow
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        height: card.rowHeight

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: list.currentIndex = result.index
                            onClicked: launcher.launchItem(result.modelData)
                        }

                        // App or calculator icon
                        Item {
                            id: iconWrap
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            width: 30
                            height: 30

                            Image {
                                id: icon
                                anchors.fill: parent
                                visible: !result.isCalc
                                sourceSize: Qt.size(32, 32)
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

                            Rectangle {
                                anchors.fill: parent
                                visible: result.isCalc || icon.status !== Image.Ready
                                radius: 8
                                color: result.isCalc ? Qt.alpha(Theme.accent, 0.22) : Theme.hover

                                BarText {
                                    anchors.centerIn: parent
                                    font.family: result.isCalc ? Theme.fontIcon : Theme.fontSans
                                    font.pixelSize: result.isCalc ? 16 : 14
                                    text: result.isCalc ? "󰃬" : (result.app?.name?.charAt(0).toUpperCase() || "•")
                                    color: Theme.accent
                                }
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

                            BarText {
                                width: parent.width
                                font.pixelSize: 14
                                text: result.isCalc ? ("= " + result.modelData.value) : result.app.name
                                color: result.isCalc ? Theme.accent : Theme.foreground
                            }

                            BarText {
                                width: parent.width
                                visible: text.length > 0 && (result.isCalc || text !== result.app.name)
                                text: result.isCalc ? (result.modelData.expression + " · Press Enter to copy") : (result.app?.genericName || "")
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
                                pillHeight: 22
                                active: result.actionsExpanded
                                glyph: result.actionsExpanded ? "" : "⋯"
                                accessibleName: "Application actions"
                                onActivated: {
                                    list.currentIndex = result.index
                                    launcher.expandedAppId = result.actionsExpanded ? "" : result.app.id
                                }
                            }

                            BarText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: result.selected
                                text: "↵"
                                font.pixelSize: 16
                                color: Theme.accent
                                Accessible.ignored: true
                            }
                        }
                    }

                    // Expandable Desktop Entry Actions
                    Flow {
                        id: actionsFlow
                        visible: result.actionsExpanded
                        anchors {
                            top: mainRow.bottom
                            left: parent.left
                            right: parent.right
                            leftMargin: 54
                            rightMargin: 12
                        }
                        spacing: 6

                        Repeater {
                            model: result.actionsExpanded ? (result.app?.actions ?? []) : []
                            delegate: GlassButton {
                                required property var modelData
                                pillHeight: 24
                                label: modelData.name || modelData.id
                                onActivated: launcher.launchAction(result.app, modelData)
                            }
                        }
                    }

                    HoverHandler { id: rowHover }
                }
            }

            BarText {
                id: empty
                visible: launcher.showResults && !list.count
                anchors.horizontalCenter: parent.horizontalCenter
                y: list.y
                height: card.rowHeight
                font.weight: Font.Normal
                color: Theme.secondary
                text: "No matching applications"
            }
        }
    }
}
