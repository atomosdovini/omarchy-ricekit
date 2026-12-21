import QtQuick
import QtQuick.Shapes

// One grain of rice: RiceKit's mark, and the shape every palette is served in.
Item {
    id: root
    property color color: "white"
    property color outline: "transparent"
    property real outlineWidth: 0
    property real tilt: 24
    implicitWidth: 24
    implicitHeight: 60

    Shape {
        width: 40
        height: 100
        anchors.centerIn: parent
        scale: Math.min(root.width / 40, root.height / 100)
        rotation: root.tilt
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeColor: root.outlineWidth > 0 ? root.outline : "transparent"
            strokeWidth: root.outlineWidth > 0 ? root.outlineWidth * 100 / root.height : -1
            PathSvg { path: "M23 1 C35 6 40 34 39 60 C38 86 31 99 19 99 C7 99 0 82 1 56 C2 28 10 -4 23 1 Z" }
        }
    }
}
