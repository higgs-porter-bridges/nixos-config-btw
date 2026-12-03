import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property NotificationStore store
    required property bool showOnOutput
    required property int barHeight
    visible: showOnOutput && store.toasts.length > 0
    anchors { top: true; right: true }
    margins { top: barHeight + 8; right: 10 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.min(370, (screen?.width ?? 390) - 20)
    implicitHeight: column.implicitHeight
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    Column {
        id: column
        width: parent.width
        spacing: 8
        Repeater {
            model: window.showOnOutput ? window.store.toasts : []
            NotificationCard {
                required property var modelData
                width: column.width
                entry: modelData
                condensed: true
            }
        }
    }
}
