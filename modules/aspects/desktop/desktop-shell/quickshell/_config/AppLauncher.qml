import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "Palette.js" as Palette

PanelWindow {
    id: launcher
    visible: false
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-app-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    property bool browseAll: false
    readonly property string query: search.text.trim().toLowerCase()
    readonly property bool showResults: query.length > 0 || browseAll

    function openOn(output) {
        if (!output) return
        screen = output
        browseAll = false
        search.clear()
        visible = true
        search.forceActiveFocus()
    }

    function launch(app) {
        if (!app) return
        visible = false
        if (app.runInTerminal) {
            Quickshell.execDetached({command: ["ghostty", "-e", ...app.command], workingDirectory: app.workingDirectory})
        } else {
            app.execute()
        }
    }

    readonly property var matches: {
        if (!visible || !showResults) return []
        const words = query.split(/\s+/)
        const apps = DesktopEntries.applications.values.filter(app => {
            const fields = [app.name, app.genericName, app.id, ...app.keywords].join(" ").toLowerCase()
            return words.every(word => fields.includes(word))
        })
        return apps.sort((a, b) => {
            const prefix = Number(b.name.toLowerCase().startsWith(query)) - Number(a.name.toLowerCase().startsWith(query))
            return prefix || a.name.localeCompare(b.name)
        })
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!card.contains(mapToItem(card, mouse.x, mouse.y))) launcher.visible = false
        }
    }
    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 28
        offset.y: 8
        color: Qt.alpha(Palette.bg0, 0.6)
    }

    Rectangle {
        id: card
        readonly property int fieldHeight: 66
        readonly property int rowHeight: 48
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(640, launcher.width - 32)
        y: Math.max(8, Math.min(launcher.height * 0.30, (launcher.height - fieldHeight) / 2))
        height: fieldHeight + (launcher.showResults ? 16 + (list.count ? list.height : empty.height) : 0)
        radius: 18
        color: Qt.alpha(Palette.background, 0.65)
        border.color: Qt.alpha(Palette.border, 0.45)

        BarText {
            id: searchIcon
            x: 22
            height: card.fieldHeight
            text: ""
            font.family: "0xProto Nerd Font"
            font.pixelSize: 24
            font.weight: Font.Normal
            color: Palette.secondary
        }
        TextField {
            id: search
            anchors { left: searchIcon.right; leftMargin: 16; right: browse.left; rightMargin: 12 }
            height: card.fieldHeight
            padding: 0
            background: null
            placeholderText: "Search applications"
            Accessible.name: placeholderText
            font.family: "Noto Sans"
            font.pixelSize: 24
            color: Palette.foreground
            placeholderTextColor: Palette.secondary
            selectionColor: Palette.accent
            selectedTextColor: Palette.background
            onTextEdited: launcher.browseAll = false
            Keys.onEscapePressed: launcher.visible = false
            Keys.onDownPressed: {
                if (launcher.showResults) list.incrementCurrentIndex()
                else launcher.browseAll = true
            }
            Keys.onUpPressed: list.decrementCurrentIndex()
            onAccepted: launcher.launch(launcher.matches[list.currentIndex])
        }
        BarText {
            id: browse
            anchors { right: parent.right; rightMargin: 14 }
            width: 32
            height: card.fieldHeight
            visible: launcher.query.length === 0
            horizontalAlignment: Text.AlignHCenter
            font.family: "0xProto Nerd Font"
            font.weight: Font.Normal
            color: Palette.secondary
            text: launcher.browseAll ? "" : ""
            Accessible.role: Accessible.Button
            Accessible.name: launcher.browseAll ? "Hide applications" : "Browse applications"
            Accessible.onPressAction: launcher.browseAll = !launcher.browseAll
            TapHandler { onTapped: launcher.browseAll = !launcher.browseAll }
        }

        Rectangle {
            visible: launcher.showResults
            x: 1; y: card.fieldHeight
            width: parent.width - 2; height: 1
            color: Qt.alpha(Palette.border, 0.35)
        }
        ListView {
            id: list
            x: 8; y: card.fieldHeight + 8
            width: parent.width - 16
            height: Math.max(0, Math.min(Math.min(count, 6) * card.rowHeight,
                                         launcher.height - card.y - y - 24))
            model: launcher.matches
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            onModelChanged: {
                currentIndex = launcher.matches.length ? 0 : -1
                positionViewAtBeginning()
            }
            delegate: Rectangle {
                id: result
                required property var modelData
                required property int index
                readonly property string appIcon: modelData.icon
                readonly property bool selected: ListView.isCurrentItem
                width: ListView.view.width
                height: card.rowHeight
                radius: 10
                color: selected ? Qt.alpha(Palette.accent, 0.22) : "transparent"
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.name
                Accessible.selected: selected
                Accessible.onPressAction: launcher.launch(modelData)

                Image {
                    id: icon
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 30; height: 30
                    sourceSize: Qt.size(30, 30)
                    source: !result.appIcon ? "" : result.appIcon.startsWith("/") ? "file://" + result.appIcon
                                                                                  : Quickshell.iconPath(result.appIcon, true)
                    fillMode: Image.PreserveAspectFit
                }
                Rectangle {
                    anchors.fill: icon
                    visible: icon.status !== Image.Ready
                    radius: 7
                    color: Palette.hover
                    BarText {
                        anchors.centerIn: parent
                        text: result.modelData.name.charAt(0).toUpperCase()
                        color: Palette.accent
                    }
                }

                Column {
                    anchors { left: icon.right; leftMargin: 12; right: enterHint.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    BarText {
                        width: parent.width
                        text: result.modelData.name
                    }
                    BarText {
                        width: parent.width
                        visible: text.length > 0 && text !== result.modelData.name
                        text: result.modelData.genericName
                        color: Palette.secondary
                        font.pixelSize: 11
                        font.weight: Font.Normal
                    }
                }
                BarText {
                    id: enterHint
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    visible: result.selected
                    text: "↵"
                    font.pixelSize: 18
                    color: Palette.accent
                    Accessible.ignored: true
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: list.currentIndex = result.index
                    onClicked: launcher.launch(result.modelData)
                }
            }
        }
        BarText {
            id: empty
            visible: launcher.showResults && !list.count
            anchors.horizontalCenter: parent.horizontalCenter
            y: list.y
            height: card.rowHeight
            font.weight: Font.Normal
            color: Palette.secondary
            text: "No matching applications"
        }
    }
}
