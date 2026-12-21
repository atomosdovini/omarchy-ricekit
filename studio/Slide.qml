import QtQuick
import qs.Commons as Commons

// A labelled slider. Double-click puts the default back.
Item {
    id: root
    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property real initial: 0.5
    property string shown: Math.round((value - from) / (to - from) * 100)
    signal moved(real v)
    width: parent ? parent.width : 200
    height: Commons.Style.space(30)
    activeFocusOnTab: true
    function put(v) { moved(Math.max(from, Math.min(to, Math.round(v * 200) / 200))) }
    Keys.onLeftPressed: put(value - (to - from) / 20)
    Keys.onRightPressed: put(value + (to - from) / 20)
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Txt { id: name; text: root.label; width: Commons.Style.space(86); anchors.verticalCenter: parent.verticalCenter; dim: true }
    Item {
        id: track
        anchors { left: name.right; right: num.left; rightMargin: Commons.Style.space(6); verticalCenter: parent.verticalCenter }
        height: parent.height
        readonly property real t: (root.value - root.from) / (root.to - root.from)
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Qt.alpha(Commons.Color.foreground, 0.16) }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * track.t; height: 4; radius: 2; color: Commons.Color.accent }
        Rectangle {
            x: (track.width - width) * track.t; anchors.verticalCenter: parent.verticalCenter
            width: Commons.Style.space(area.containsMouse || area.pressed || root.activeFocus ? 14 : 11); height: width; radius: width / 2
            color: Commons.Color.foreground; border.width: root.activeFocus ? 2 : 0; border.color: Commons.Color.accent
        }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
            function go(x) { root.put(root.from + Math.max(0, Math.min(1, x / width)) * (root.to - root.from)) }
            onPressed: function (e) { go(e.x) }
            onPositionChanged: function (e) { if (pressed) go(e.x) }
            onDoubleClicked: root.put(root.initial)
        }
    }
    Txt { id: num; text: root.shown; width: Commons.Style.space(30); anchors.right: parent.right; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; dim: true }
}
