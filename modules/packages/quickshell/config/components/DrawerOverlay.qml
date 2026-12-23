import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: drawer

    property bool open: false
    property real enterProgress: 0
    property string namespace: "quickshell-drawer"
    property int preferredWidth: 344
    property int minWidth: 280
    property real contentHeight: 200

    readonly property real maxSheetHeight: Math.max(240, drawer.height - Theme.barMargin * 2)
    readonly property alias sheetItem: sheet
    default property alias content: sheet.data

    signal aboutToOpen()

    function openOn(output) {
        if (output) screen = output
        aboutToOpen()
        open = true
    }

    function close() {
        open = false
    }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: drawer.namespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: sheet; radius: sheet.radius }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: drawer.open
        onActivated: drawer.close()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            if (!sheet.contains(mapToItem(sheet, mouse.x, mouse.y))) drawer.close()
        }
    }

    NumberAnimation {
        id: enterAnim
        target: drawer
        property: "enterProgress"
        from: 0
        to: 1
        duration: 140
        easing.type: Easing.OutCubic
    }

    onOpenChanged: {
        if (open) {
            enterProgress = 0
            enterAnim.restart()
        } else {
            enterAnim.stop()
            enterProgress = 0
        }
    }

    Item {
        x: Theme.barOuterWidth + Theme.barMargin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barMargin
        width: Math.min(drawer.preferredWidth, Math.max(drawer.minWidth, drawer.width - Theme.barOuterWidth - Theme.barMargin * 2))
        height: sheet.height
        opacity: 0.35 + 0.65 * drawer.enterProgress

        RectangularShadow {
            anchors.fill: sheet
            radius: sheet.radius
            blur: 26
            offset.y: 8
            color: Theme.shadowColor
        }

        PanelSurface {
            id: sheet
            width: parent.width
            height: Math.min(drawer.contentHeight, drawer.maxSheetHeight)
            radius: Theme.radiusXl

            Behavior on height {
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }
        }
    }
}
