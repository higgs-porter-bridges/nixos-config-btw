import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.Pipewire
import "Palette.js" as Palette

Column {
    id: column
    required property PanelWindow panel
    required property NotificationStore store
    required property bool compact
    spacing: compact ? 4 : 6

    readonly property var device: Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wired)
                               ?? Networking.devices.values.find(d => d.connected && d.type === DeviceType.Wifi)
    readonly property bool wireless: device?.type === DeviceType.Wifi
    readonly property string wifiName: wireless ? (device.networks.values.find(n => n.connected)?.name ?? "Wi-Fi") : ""
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var output: Pipewire.defaultAudioSink

    PwObjectTracker { objects: [column.mic, column.output] }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Glyph: BarText {
        font.family: "0xProto Nerd Font"
        font.pixelSize: 15
        font.weight: Font.Normal
        horizontalAlignment: Text.AlignHCenter
        width: column.width
        height: 24
        elide: Text.ElideNone
    }
    component ActionGlyph: Glyph {
        signal activated()
        Accessible.role: Accessible.Button
        Accessible.onPressAction: if (enabled) activated()
        TapHandler { onTapped: if (parent.enabled) parent.activated() }
    }
    component AudioButton: ActionGlyph {
        required property PwNode node
        required property string activeGlyph
        required property string mutedGlyph
        readonly property bool muted: node?.audio?.muted ?? false
        enabled: !!node?.ready && !!node?.audio
        Accessible.checkable: true
        Accessible.checked: muted
        text: enabled && !muted ? activeGlyph : mutedGlyph
        onActivated: node.audio.muted = !node.audio.muted
    }

    Glyph {
        text: column.wireless ? "" : column.device ? "󰈀" : "󰖪"
        Accessible.name: column.wireless ? column.wifiName : column.device ? "Wired network" : "Disconnected"
    }
    AudioButton {
        node: column.mic
        Accessible.name: "Mute microphone"
        activeGlyph: "󰍬"
        mutedGlyph: "󰍭"
    }
    AudioButton {
        node: column.output
        Accessible.name: "Mute sound"
        activeGlyph: "󰋋"
        mutedGlyph: "󰟎"
    }
    ActionGlyph {
        text: column.store.history.length ? "󰂚" : "󰂜"
        color: center.visible || column.store.unread ? Palette.accent : Palette.foreground
        Accessible.name: "Notifications"
        onActivated: center.visible = !center.visible
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 14
        height: 1
        color: Qt.alpha(Palette.border, 0.5)
    }

    Column {
        width: column.width
        spacing: 0
        BarText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 12
            font.weight: Font.DemiBold
            text: Qt.formatDateTime(clock.date, "HH")
        }
        BarText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 12
            font.weight: Font.DemiBold
            text: Qt.formatDateTime(clock.date, "mm")
        }
        BarText {
            visible: !column.compact
            width: parent.width
            topPadding: 3
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 10
            font.weight: Font.Medium
            color: Palette.secondary
            text: Qt.formatDateTime(clock.date, "ddd")
        }
        BarText {
            visible: !column.compact
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 10
            font.weight: Font.Medium
            color: Palette.secondary
            text: Qt.formatDateTime(clock.date, "dd")
        }
    }

    NotificationCenter {
        id: center
        panel: column.panel
        store: column.store
    }
}
