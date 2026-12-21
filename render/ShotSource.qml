import QtQuick
import QtQuick.Effects

// Bakes crop and redactions into the one texture every template samples.
// Templates never see the picture underneath, so no layout can reveal it.
Item {
    id: root
    property url source: ""
    property var redactions: []
    property var crop: null
    // The picture before cropping, for the redaction editor.
    readonly property real fullWidth: picture.implicitWidth
    readonly property real fullHeight: picture.implicitHeight
    readonly property var area: crop || { x: 0, y: 0, w: 1, h: 1 }
    readonly property real shotWidth: Math.max(1, Math.round(fullWidth * area.w))
    readonly property real shotHeight: Math.max(1, Math.round(fullHeight * area.h))
    readonly property bool ready: picture.status === Image.Ready
    readonly property bool failed: picture.status === Image.Error
    readonly property alias texture: baked
    readonly property alias fullTexture: full
    readonly property alias board: board
    visible: false

    function refresh() { full.scheduleUpdate(); baked.scheduleUpdate() }
    onRedactionsChanged: Qt.callLater(refresh)
    onCropChanged: Qt.callLater(refresh)
    onReadyChanged: if (ready) Qt.callLater(refresh)

    Item {
        id: board
        width: Math.max(1, root.fullWidth)
        height: Math.max(1, root.fullHeight)
        Image {
            id: picture
            source: root.source
            asynchronous: true
            cache: false
            mipmap: true
        }
        Repeater {
            model: root.redactions
            Item {
                id: patch
                required property var modelData
                // Anything unknown is covered, never shown.
                readonly property bool solid: modelData.kind !== "pixel" && modelData.kind !== "blur"
                x: modelData.x * board.width
                y: modelData.y * board.height
                width: Math.max(1, modelData.w * board.width)
                height: Math.max(1, modelData.h * board.height)
                clip: true
                Rectangle { anchors.fill: parent; visible: patch.solid; color: patch.modelData.color || "#101114" }
                // Coarse enough that text is gone, not just hard to read.
                ShaderEffectSource {
                    id: coarse
                    readonly property real cell: Math.max(14, board.height / (patch.modelData.kind === "blur" ? 40 : 60))
                    anchors.fill: parent
                    visible: patch.modelData.kind === "pixel"
                    sourceItem: patch.solid ? null : picture
                    sourceRect: Qt.rect(patch.x, patch.y, patch.width, patch.height)
                    textureSize: Qt.size(Math.max(1, Math.round(patch.width / cell)), Math.max(1, Math.round(patch.height / cell)))
                    smooth: patch.modelData.kind === "blur"
                    live: true
                    recursive: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: coarse
                    visible: patch.modelData.kind === "blur"
                    blurEnabled: true
                    blurMax: 40
                    blur: 1
                    autoPaddingEnabled: false
                }
            }
        }
    }
    ShaderEffectSource {
        id: full
        width: board.width; height: board.height
        sourceItem: board
        live: false; mipmap: true
        textureSize: Qt.size(board.width, board.height)
    }
    ShaderEffectSource {
        id: baked
        width: root.shotWidth; height: root.shotHeight
        sourceItem: board
        sourceRect: Qt.rect(root.area.x * board.width, root.area.y * board.height, root.shotWidth, root.shotHeight)
        textureSize: Qt.size(root.shotWidth, root.shotHeight)
        live: false; mipmap: true
    }
}
