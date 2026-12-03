import QtQuick
import QtQuick.Layouts
import Quickshell
import "Palette.js" as Palette

PanelSurface {
    id: card
    required property NotificationEntry entry
    property bool condensed: false
    readonly property color accent: entry.critical ? Palette.pink : Palette.accent
    implicitHeight: content.implicitHeight + 24
    color: condensed ? Qt.alpha(Palette.surface, 0.97) : "transparent"
    border.width: condensed ? 1 : 0
    border.color: entry.critical ? Qt.tint(Palette.border, Qt.alpha(Palette.pink, 0.45)) : Palette.border

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 36
            implicitHeight: 36
            radius: 10
            color: Qt.tint(Palette.surface, Qt.alpha(card.accent, 0.13))

            Image {
                id: icon
                anchors.centerIn: parent
                width: 26; height: 26
                sourceSize: Qt.size(26, 26)
                fillMode: Image.PreserveAspectFit
                readonly property string iconName: card.entry.appIcon
                source: !iconName ? "" : iconName.startsWith("file:") ? iconName
                    : iconName.startsWith("/") ? "file://" + iconName : Quickshell.iconPath(iconName, true)
            }
            BarText {
                anchors.centerIn: parent
                visible: icon.status !== Image.Ready
                color: card.accent
                text: card.entry.app.trim().charAt(0).toUpperCase() || "•"
                font.pixelSize: 17
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                BarText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: card.entry.critical ? Palette.pink : Palette.secondary
                    text: card.entry.app
                }
                BarText {
                    font.pixelSize: 11
                    font.weight: Font.Normal
                    color: Palette.secondary
                    text: Qt.formatTime(card.entry.received, "HH:mm")
                }
                NotificationButton {
                    compact: true
                    label: "×"
                    accessibleName: "Dismiss notification"
                    onActivated: card.entry.dismiss()
                }
            }
            BarText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: text.length > 0
                font.weight: Font.Bold
                maximumLineCount: card.condensed ? 2 : 8
                wrapMode: Text.Wrap
                text: card.entry.title
            }
            BarText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: text.length > 0
                font.pixelSize: 13
                font.weight: Font.Normal
                color: Palette.secondary
                maximumLineCount: card.condensed ? 3 : 128
                wrapMode: Text.Wrap
                text: card.entry.body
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
