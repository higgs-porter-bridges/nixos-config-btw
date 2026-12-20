import QtQuick
import "../services"

Text {
    color: Theme.foreground
    font.family: Theme.fontSans
    font.pixelSize: 13
    font.weight: Font.DemiBold
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    maximumLineCount: 1
    elide: Text.ElideRight
}
