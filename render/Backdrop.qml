import QtQuick
import QtQuick.Effects

// A picture blurred into light. Works on a small copy and scales it up: the
// result has no detail to lose, and it stays cheap at 4K.
Item {
    id: root
    property url source: ""
    property real blur: 1
    readonly property bool ready: picture.status === Image.Ready
    clip: true
    Item {
        id: small
        readonly property real k: Math.max(1, root.width / 400)
        width: root.width / k
        height: root.height / k
        scale: k
        transformOrigin: Item.TopLeft
        Image {
            id: picture
            anchors.fill: parent
            anchors.margins: -24
            source: root.source
            sourceSize.width: 640
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }
        MultiEffect {
            anchors.fill: picture
            source: picture
            blurEnabled: true
            blurMax: 48
            blur: root.blur
            saturation: 0.12
            visible: picture.status === Image.Ready
        }
    }
}
