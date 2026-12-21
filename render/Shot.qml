import QtQuick
import QtQuick.Effects

// The framed desktop: shadow, picture and border, following the user's style.
// Give it a box; it fits the capture inside without stretching it.
Item {
    id: root
    required property var s
    property var texture: s.texture
    property real shotWidth: s.shotWidth
    property real shotHeight: s.shotHeight
    property real boxX: 0
    property real boxY: 0
    property real boxWidth: 100
    property real boxHeight: 100
    property bool styled: true
    property real radius: s.frameRadius
    property real depth: 1
    property color edge: Qt.alpha(s.roles.ink, 0.16)

    readonly property var fit: s.contain(shotWidth, shotHeight, boxWidth, boxHeight)
    readonly property real zoom: styled ? Math.min(1, s.doc.shotScale) : 1

    width: fit.w * zoom
    height: fit.h * zoom
    x: boxX + (boxWidth - width) * (styled ? s.doc.alignX : 0.5)
    y: boxY + (boxHeight - height) * (styled ? s.doc.alignY : 0.5)

    // Two shadows, as real light gives: a wide soft one and a tight contact.
    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 30 + 130 * root.s.doc.soft * root.depth
        spread: -6
        offset.y: 14 + 34 * root.s.doc.soft * root.depth
        color: Qt.rgba(0, 0, 0, (root.s.roles.dark ? 0.85 : 0.42) * root.s.doc.shadow)
        visible: root.s.doc.shadow > 0
    }
    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 10
        offset.y: 3
        color: Qt.rgba(0, 0, 0, (root.s.roles.dark ? 0.6 : 0.25) * root.s.doc.shadow)
        visible: root.s.doc.shadow > 0
    }
    Frame {
        anchors.fill: parent
        source: root.texture
        radius: root.radius
        strokeWidth: root.s.borderWidth > 0 ? root.s.borderWidth : 1
        // Without a chosen border, a faint edge keeps dark desktops off dark pages.
        stroke: root.s.borderWidth > 0 ? root.s.borderColor : root.edge
    }
}
