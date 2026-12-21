import QtQuick
import qs.Commons as Commons

Item {
    id: root
    property bool on: false
    property string label: ""
    signal toggled()
    implicitWidth: Commons.Style.space(30); implicitHeight: Commons.Style.space(18)
    activeFocusOnTab: true
    Keys.onSpacePressed: toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: root.on ? Commons.Color.accent : Qt.alpha(Commons.Color.foreground, area.containsMouse ? 0.28 : 0.2)
        border.width: root.activeFocus ? 2 : 0; border.color: Commons.Color.foreground
        Behavior on color { ColorAnimation { duration: Commons.Style.duration(140) } }
    }
    Rectangle {
        width: parent.height - 6; height: width; radius: width / 2; y: 3
        x: root.on ? parent.width - width - 3 : 3
        color: root.on ? Commons.Color.background : Commons.Color.foreground
        Behavior on x { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
    }
    MouseArea { id: area; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
