import QtQuick
import qs.Commons as Commons

Text {
    property bool dim: false
    textFormat: Text.PlainText
    font.family: Commons.Style.font.family
    font.pixelSize: Commons.Style.font.body
    color: dim ? Qt.alpha(Commons.Color.foreground, 0.66) : Commons.Color.foreground
    elide: Text.ElideRight
}
