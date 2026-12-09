import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "Palette.js" as Palette

Item {
    id: card
    required property NotificationEntry entry
    property bool condensed: false
    property int stackCount: 1
    property date now: new Date()
    signal activated()

    readonly property alias surfaceItem: surface
    readonly property int cardRadius: surface.radius
    readonly property color accent: entry.critical ? Palette.pink : Palette.accent
    readonly property string primaryTitle: entry.title || entry.app || "Notification"
    readonly property string bodyText: entry.body || (entry.title && entry.app && entry.app.toLowerCase() !== entry.title.toLowerCase() ? entry.app : "")
    readonly property int stackExtraHeight: stackCount >= 3 ? 11 : stackCount === 2 ? 6 : 0

    implicitHeight: surface.implicitHeight + stackExtraHeight

    function formatTime(received, current) {
        if (!received) return ""
        const diffMs = current.getTime() - received.getTime()
        if (diffMs < 60000) return "now"
        const today = new Date(current.getFullYear(), current.getMonth(), current.getDate())
        const recDay = new Date(received.getFullYear(), received.getMonth(), received.getDate())
        const dayDiff = Math.round((today.getTime() - recDay.getTime()) / 86400000)
        const timeStr = Qt.formatTime(received, "HH:mm")
        if (dayDiff === 0) return timeStr
        if (dayDiff === 1) return "Yesterday, " + timeStr
        return Qt.formatDate(received, "ddd") + ", " + timeStr
    }

    Item {
        id: stackSlice2
        visible: card.stackCount >= 3
        anchors { top: stackSlice1.bottom; left: surface.left; right: surface.right; leftMargin: 20; rightMargin: 20 }
        height: 5
        clip: true
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 24
            radius: 12
            color: Qt.alpha(Palette.background, 0.46)
            border.width: 1
            border.color: Qt.alpha(Palette.border, 0.28)
        }
    }

    Item {
        id: stackSlice1
        visible: card.stackCount >= 2
        anchors { top: surface.bottom; left: surface.left; right: surface.right; leftMargin: 10; rightMargin: 10 }
        height: 6
        clip: true
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 24
            radius: 14
            color: Qt.alpha(Palette.background, 0.56)
            border.width: 1
            border.color: Qt.alpha(Palette.border, 0.36)
        }
    }

    RectangularShadow {
        anchors.fill: surface
        radius: surface.radius
        blur: 20
        offset.y: 6
        color: Qt.alpha(Palette.bg0, 0.45)
    }

    PanelSurface {
        id: surface
        anchors { top: parent.top; left: parent.left; right: parent.right }
        implicitHeight: Math.max(62, content.implicitHeight + 24)
        height: implicitHeight
        color: hover.hovered && card.stackCount > 1 ? Qt.alpha(Palette.surface, 0.70) : Qt.alpha(Palette.background, 0.65)
        border.color: card.entry.critical ? Qt.alpha(Palette.pink, 0.60) : Qt.alpha(Palette.border, 0.45)

        HoverHandler { id: hover }
        TapHandler { onTapped: card.activated() }

        RowLayout {
            id: content
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 13; rightMargin: 14 }
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                radius: 9
                color: Qt.alpha(Qt.tint(Palette.surface, Qt.alpha(card.accent, 0.16)), 0.78)

                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: 30; height: 30
                    sourceSize: Qt.size(30, 30)
                    fillMode: Image.PreserveAspectFit
                    readonly property string iconName: card.entry.appIcon
                    source: !iconName ? "" : iconName.startsWith("file:") ? iconName
                        : iconName.startsWith("/") ? "file://" + iconName : Quickshell.iconPath(iconName, true)
                }
                BarText {
                    anchors.centerIn: parent
                    visible: icon.status !== Image.Ready
                    color: card.accent
                    text: (card.entry.app || card.primaryTitle).trim().charAt(0).toUpperCase() || "•"
                    font.pixelSize: 18
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1

                BarText {
                    visible: card.entry.critical
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.6
                    color: Palette.pink
                    text: "TIME SENSITIVE"
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BarText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Palette.foreground
                        text: card.primaryTitle
                    }

                    BarText {
                        visible: !hover.hovered && !dismissBtn.visualFocus
                        font.pixelSize: 11
                        font.weight: Font.Normal
                        color: Palette.secondary
                        text: card.formatTime(card.entry.received, card.now)
                    }

                    NotificationButton {
                        id: dismissBtn
                        visible: hover.hovered || dismissBtn.visualFocus
                        compact: true
                        pillHeight: 20
                        label: "×"
                        accessibleName: "Dismiss notification"
                        onActivated: card.entry.dismiss()
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: text.length > 0
                    font.pixelSize: 13
                    font.weight: Font.Normal
                    color: Qt.alpha(Palette.foreground, 0.88)
                    maximumLineCount: card.condensed ? 3 : 6
                    wrapMode: Text.Wrap
                    text: card.bodyText
                }

                Flow {
                    id: actions
                    Layout.topMargin: 6
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: actionList.count > 0
                    spacing: 6
                    Repeater {
                        id: actionList
                        model: card.entry.notice?.actions ?? []
                        NotificationButton {
                            required property var modelData
                            width: Math.min(implicitWidth, actions.width)
                            label: modelData.text || "Open"
                            onActivated: modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
