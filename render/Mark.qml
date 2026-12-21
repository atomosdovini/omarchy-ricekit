import QtQuick
import QtQuick.Shapes

// The logo: a grain held between two crop corners.
Item {
    id: root
    property color color: "white"
    property color grain: color
    property real size: 24
    width: size
    height: size
    Shape {
        width: 64; height: 64
        scale: root.size / 64
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeColor: root.color; strokeWidth: 6; joinStyle: ShapePath.MiterJoin; capStyle: ShapePath.FlatCap
            PathSvg { path: "M5 27 V5 H27 M59 37 V59 H37" }
        }
    }
    Grain {
        anchors.centerIn: parent
        width: root.size * 0.27; height: root.size * 0.66
        color: root.grain
        tilt: 34
    }
}
