import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

PopupWindow {
    id: popup

    required property PanelWindow barWindow
    property Item anchorItem: null
    property var menuStack: []
    property bool open: false

    readonly property var currentEntry: menuStack.length > 0 ? menuStack[menuStack.length - 1] : null
    readonly property var currentHandle: currentEntry ? currentEntry.handle : null

    function openFor(item, menuHandle, title) {
        if (!item || !menuHandle) return
        anchorItem = item
        menuStack = [{ handle: menuHandle, title: title || "" }]
        open = true
        anchor.updateAnchor()
    }

    function close() {
        open = false
    }

    onVisibleChanged: {
        if (!visible) menuStack = []
    }
    onCurrentHandleChanged: {
        menuFlick.contentY = 0
    }
    onClosed: open = false

    readonly property int maxContentHeight: 420
    visible: open && anchorItem !== null && currentHandle !== null
    color: "transparent"
    grabFocus: open
    implicitWidth: Math.min(264, Math.max(180, Math.ceil(card.implicitWidth) + 28))
    implicitHeight: Math.min(maxContentHeight + 40, Math.ceil(card.implicitHeight) + 28)

    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    anchor {
        window: popup.barWindow
        item: popup.anchorItem
        edges: Edges.Right
        gravity: Edges.Right
        adjustment: PopupAdjustment.SlideY | PopupAdjustment.FlipX
        margins.left: 8
    }

    QsMenuOpener {
        id: opener
        menu: popup.currentHandle
    }

    Shortcut {
        sequence: "Escape"
        enabled: popup.open
        onActivated: {
            if (popup.menuStack.length > 1) {
                popup.menuStack = popup.menuStack.slice(0, -1)
            } else {
                popup.close()
            }
        }
    }

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 20
        offset.y: 6
        color: Theme.shadowColor
    }

    PanelSurface {
        id: card
        anchors.centerIn: parent
        width: Math.max(176, Math.min(236, menuColumn.implicitWidth + 12 + (menuFlick.hasScrollbar ? 8 : 0)))
        implicitWidth: width
        implicitHeight: Math.min(popup.maxContentHeight, menuColumn.implicitHeight) + 12
        height: implicitHeight
        radius: Theme.radiusMd

        Flickable {
            id: menuFlick
            readonly property bool hasScrollbar: contentHeight > height + 1
            anchors { fill: parent; margins: 6 }
            contentWidth: width
            contentHeight: menuColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                id: menuScroll
                policy: menuFlick.hasScrollbar ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                width: 4
                padding: 0
                contentItem: Rectangle {
                    implicitWidth: 4
                    radius: 2
                    color: menuScroll.pressed ? Theme.accent
                         : menuScroll.hovered ? Qt.alpha(Theme.fg0, 0.42)
                         : Qt.alpha(Theme.fg0, 0.22)
                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                }
                background: Item {}
            }

            Column {
                id: menuColumn
                width: menuFlick.width - (menuFlick.hasScrollbar ? 8 : 0)
                spacing: 2

                // Back row when inside a submenu
                Rectangle {
                    visible: popup.menuStack.length > 1
                    width: parent.width
                    height: visible ? 28 : 0
                    radius: Theme.radiusSm
                    color: backHover.hovered ? Qt.alpha(Theme.fg0, 0.11) : "transparent"

                    HoverHandler { id: backHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: popup.menuStack = popup.menuStack.slice(0, -1) }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 6
                        SymbolIcon {
                            size: 16
                            color: Theme.accent
                            name: "chevron_left"
                        }
                        BarText {
                            Layout.fillWidth: true
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: Theme.secondary
                            text: popup.currentEntry?.title || "Back"
                        }
                    }
                }

                Repeater {
                    model: opener.children
                    delegate: Item {
                        id: rowWrap
                        required property var modelData
                        readonly property bool isSep: !!modelData?.isSeparator
                        width: menuColumn.width
                        height: isSep ? 9 : 28

                        Rectangle {
                            visible: rowWrap.isSep
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 6 }
                            height: 1
                            color: Theme.glassSubtleBorder
                        }

                        Rectangle {
                            visible: !rowWrap.isSep
                            anchors.fill: parent
                            radius: Theme.radiusSm
                            color: itemHover.hovered && rowWrap.modelData.enabled ? Qt.alpha(Theme.fg0, 0.12) : "transparent"

                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            HoverHandler {
                                id: itemHover
                                cursorShape: rowWrap.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            }

                            TapHandler {
                                onTapped: {
                                    if (!rowWrap.modelData.enabled) return
                                    if (rowWrap.modelData.hasChildren) {
                                        popup.menuStack = popup.menuStack.concat([{
                                            handle: rowWrap.modelData,
                                            title: rowWrap.modelData.text
                                        }])
                                    } else {
                                        rowWrap.modelData.triggered()
                                        popup.close()
                                    }
                                }
                            }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                spacing: 8

                                SymbolIcon {
                                    visible: rowWrap.modelData.buttonType !== QsMenuButtonType.None
                                    Layout.preferredWidth: 14
                                    size: 14
                                    color: rowWrap.modelData.checkState === Qt.Checked ? Theme.accent : Theme.muted
                                    name: rowWrap.modelData.buttonType === QsMenuButtonType.RadioButton
                                        ? (rowWrap.modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked")
                                        : "check"
                                    opacity: rowWrap.modelData.buttonType !== QsMenuButtonType.RadioButton && rowWrap.modelData.checkState !== Qt.Checked ? 0 : 1
                                }

                                Image {
                                    visible: (rowWrap.modelData.icon || "").length > 0 && status === Image.Ready
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                    readonly property int dprSize: Math.max(24, Math.ceil(14 * (Screen.devicePixelRatio || 1)))
                                    sourceSize: Qt.size(dprSize, dprSize)
                                    fillMode: Image.PreserveAspectFit
                                    source: rowWrap.modelData.icon || ""
                                }

                                BarText {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: rowWrap.modelData.enabled ? Theme.foreground : Theme.muted
                                    text: rowWrap.modelData.text || ""
                                }

                                SymbolIcon {
                                    visible: rowWrap.modelData.hasChildren
                                    size: 15
                                    color: Theme.secondary
                                    name: "chevron_right"
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
