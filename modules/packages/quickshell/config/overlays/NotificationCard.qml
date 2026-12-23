import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../services"
import "../components"

Item {
    id: card

    required property NotificationEntry entry
    property bool condensed: false
    property bool standalone: true
    property bool pauseOnHover: false
    property int stackCount: 1

    signal activated()
    signal actionInvoked()

    readonly property alias surfaceItem: surface
    readonly property int cardRadius: surface.radius
    readonly property color accent: entry.critical ? Theme.warning : Theme.accent
    readonly property string primaryTitle: entry.title || entry.app || "Notification"
    readonly property string bodyText: entry.body || (entry.title && entry.app && entry.app.toLowerCase() !== entry.title.toLowerCase() ? entry.app : "")
    readonly property int stackExtraHeight: stackCount >= 3 ? 10 : stackCount === 2 ? 5 : 0

    implicitHeight: surface.implicitHeight + stackExtraHeight

    function resolveImageSource(raw) {
        if (!raw) return ""
        if (raw.startsWith("image://") || raw.startsWith("file:")) return raw
        if (raw.startsWith("/")) return "file://" + raw
        return Quickshell.iconPath(raw, true)
    }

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

    // Subtle macOS-style stack depth slices
    Item {
        id: stackSlice2
        visible: card.stackCount >= 3
        anchors { top: stackSlice1.bottom; left: surface.left; right: surface.right; leftMargin: 18; rightMargin: 18 }
        height: 5
        clip: true
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 20
            radius: Theme.radiusMd - 2
            color: Qt.alpha(Theme.surface, card.standalone ? 0.30 : 0.22)
            border.width: 1
            border.color: Theme.glassSubtleBorder
        }
    }

    Item {
        id: stackSlice1
        visible: card.stackCount >= 2
        anchors { top: surface.bottom; left: surface.left; right: surface.right; leftMargin: 9; rightMargin: 9 }
        height: 5
        clip: true
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 20
            radius: Theme.radiusMd
            color: Qt.alpha(Theme.surface, card.standalone ? 0.38 : 0.28)
            border.width: 1
            border.color: Theme.glassSubtleBorder
        }
    }

    RectangularShadow {
        visible: card.standalone
        anchors.fill: surface
        radius: surface.radius
        blur: 20
        offset.y: 6
        color: Theme.shadowColor
    }

    PanelSurface {
        id: surface
        showRim: card.standalone
        anchors { top: parent.top; left: parent.left; right: parent.right }
        implicitHeight: Math.max(60, content.implicitHeight + 22)
        height: implicitHeight
        radius: card.standalone ? Theme.radiusLg : Theme.radiusMd
        color: {
            if (card.standalone) {
                return hover.hovered && (card.stackCount > 1 || !!card.entry.defaultAction)
                    ? Theme.glassHover : Theme.glassBackground
            }
            return hover.hovered
                ? Theme.glassHover
                : Theme.glassSurface
        }
        border.color: card.entry.critical ? Qt.alpha(Theme.warning, 0.62)
                    : card.standalone ? Theme.glassBorder
                    : Theme.glassSubtleBorder

        HoverHandler {
            id: hover
            cursorShape: (card.stackCount > 1 || !!card.entry.defaultAction) ? Qt.PointingHandCursor : Qt.ArrowCursor
            onHoveredChanged: {
                if (card.pauseOnHover && card.entry) card.entry.hovered = hovered
            }
        }

        TapHandler {
            onTapped: {
                if (card.stackCount > 1) {
                    card.activated()
                } else if (card.entry.invokeDefault()) {
                    card.actionInvoked()
                } else {
                    card.activated()
                }
            }
        }

        RowLayout {
            id: content
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 13 }
            spacing: 11

            // Notification image (album art / avatar) or app icon with letter fallback
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                radius: 9
                color: Qt.alpha(Qt.tint(Theme.surface, Qt.alpha(card.accent, 0.16)), 0.78)

                RoundedImage {
                    id: notifImage
                    anchors.fill: parent
                    radius: 9
                    source: card.resolveImageSource(card.entry.image)
                }

                Image {
                    id: appIconImg
                    anchors.centerIn: parent
                    visible: notifImage.status !== Image.Ready && status === Image.Ready
                    width: 26
                    height: 26
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    readonly property int dprSize: Math.max(48, Math.ceil(width * (Screen.devicePixelRatio || 1)))
                    sourceSize: Qt.size(dprSize, dprSize)
                    fillMode: Image.PreserveAspectFit
                    source: card.resolveImageSource(card.entry.appIcon)
                }

                BarText {
                    anchors.centerIn: parent
                    visible: notifImage.status !== Image.Ready && appIconImg.status !== Image.Ready
                    color: card.accent
                    text: (card.entry.app || card.primaryTitle).trim().charAt(0).toUpperCase() || "•"
                    font.pixelSize: 17
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2

                BarText {
                    visible: card.entry.critical
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    font.letterSpacing: 0.7
                    color: Theme.warning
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
                        color: Theme.foreground
                        text: card.primaryTitle
                    }

                    BarText {
                        visible: !hover.hovered && !dismissBtn.visualFocus
                        font.pixelSize: 11
                        font.weight: Font.Normal
                        color: Theme.secondary
                        text: card.formatTime(card.entry.received, Clock.now)
                    }

                    GlassButton {
                        id: dismissBtn
                        visible: hover.hovered || dismissBtn.visualFocus
                        compact: true
                        pillHeight: 20
                        symbol: "close"
                        accessibleName: "Dismiss notification"
                        onActivated: card.entry.dismiss()
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: text.length > 0
                    font.pixelSize: 12
                    font.weight: Font.Normal
                    color: Qt.alpha(Theme.foreground, 0.86)
                    maximumLineCount: card.condensed ? 3 : 5
                    wrapMode: Text.Wrap
                    text: card.bodyText
                }

                Flow {
                    id: actions
                    Layout.topMargin: 5
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: actionList.count > 0
                    spacing: 6

                    Repeater {
                        id: actionList
                        model: card.entry.buttonActions
                        GlassButton {
                            required property var modelData
                            width: Math.min(implicitWidth, actions.width)
                            pillHeight: 24
                            label: modelData.text || "Open"
                            onActivated: {
                                modelData.invoke()
                                card.actionInvoked()
                            }
                        }
                    }
                }
            }
        }
    }
}
