import QtQuick
import qs.Commons as Commons

Item {
    id: root
    property alias on: sw.on
    property string label: ""
    signal toggled()
    width: parent ? parent.width : 200
    height: Commons.Style.space(28)
    Txt { text: root.label; anchors.verticalCenter: parent.verticalCenter; width: parent.width - sw.width - 10 }
    MouseArea { anchors.fill: parent; onClicked: root.toggled() }
    Switch { id: sw; label: root.label; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; onToggled: root.toggled() }
}
