import QtQuick
import qs.Commons as Commons

Column {
    id: root
    property string title: ""
    property alias trailing: slot.data
    width: parent ? parent.width : 200
    spacing: Commons.Style.space(6)
    Item {
        visible: root.title !== ""
        width: parent.width; height: Commons.Style.space(26)
        Txt { text: root.title; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        Row { id: slot; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 4 }
    }
}
