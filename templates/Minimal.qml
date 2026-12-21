import QtQuick
import "../render"

// The desktop with even breathing room. No words unless asked for.
Item {
    id: root
    required property var s
    property alias shot: shot
    Shot {
        id: shot
        s: root.s
        boxX: root.s.margin * 0.9
        boxY: root.s.margin * 0.9
        boxWidth: parent.width - boxX * 2
        boxHeight: parent.height - boxY * 2
    }
    Label {
        s: root.s
        size: 19
        color: root.s.roles.soft
        text: root.s.doc.author
        visible: text !== "" && root.s.margin * 0.9 > 46
        anchors.right: shot.right
        y: shot.y + shot.height + (root.height - shot.y - shot.height - height) / 2
    }
}
