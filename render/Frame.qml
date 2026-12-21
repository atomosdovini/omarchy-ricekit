import QtQuick

// A picture in a rounded rectangle. `source` is any texture provider.
ShaderEffect {
    property var source
    property real radius: 0
    property size size: Qt.size(width, height)
    property var cropRect: ({ x: 0, y: 0, w: 1, h: 1 })
    property vector4d crop: Qt.vector4d(cropRect.x, cropRect.y, cropRect.w, cropRect.h)
    property color stroke: "transparent"
    property real strokeWidth: 0
    property real feather: 1
    property vector4d seam: Qt.vector4d(0, 0, 0, 0)
    fragmentShader: Qt.resolvedUrl("shaders/frame.frag.qsb")
}
