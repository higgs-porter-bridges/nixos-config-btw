import QtQuick
import "../services"

Text {
    id: root

    property string name: ""
    property int size: 17
    property bool filled: false
    property int weight: 400

    text: name
    color: Theme.foreground
    font.family: Theme.fontSymbol
    font.pixelSize: size
    font.weight: Font.Normal
    font.variableAxes: ({
        "FILL": filled ? 1 : 0,
        "wght": weight,
        "GRAD": 0,
        "opsz": 20
    })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    elide: Text.ElideNone

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
}
