import QtQuick
import qs.Commons as Commons
import "../models/Doc.js" as Doc
import "../models/Geometry.js" as Geometry
import "../render"

// Every template, drawn with this desktop. Each thumbnail is a cached picture
// that repaints only when something it shows has changed.
ListView {
    id: root
    required property var st
    property var doc: st.doc
    property bool live: false
    readonly property real thumb: height - Commons.Style.space(26)
    orientation: ListView.Horizontal
    spacing: Commons.Style.space(12)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: Doc.TEMPLATES
    interactive: contentWidth > width
    cacheBuffer: 4000
    leftMargin: Math.max(4, (width - contentWidth) / 2)
    currentIndex: Doc.TEMPLATES.findIndex(function (t) { return t.id === root.st.doc.template })
    highlightMoveDuration: Commons.Style.duration(180)

    // Dragging a slider redraws the big preview; the thumbnails follow after.
    Timer { id: settle; interval: 260; onTriggered: root.doc = root.st.doc }
    Connections { target: root.st; function onDocChanged() { settle.restart() } }

    delegate: Item {
        id: cell
        required property var modelData
        required property int index
        readonly property bool on: root.st.doc.template === modelData.id
        width: Math.max(frame.width, name.implicitWidth)
        height: root.height
        Item {
            id: frame
            height: root.thumb - 8; width: Math.round(height * Geometry.ratio(cell.modelData.aspect, root.st.shot.shotWidth, root.st.shot.shotHeight, ""))
            x: (parent.width - width) / 2
            y: cell.on ? 5 : area.containsMouse ? 5 : 7
            Behavior on y { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
            Rectangle { anchors.fill: parent; anchors.margins: -4; radius: Commons.Style.cornerRadius + (Commons.Style.cornerRadius ? 3 : 0); color: "transparent"; border.width: 2; border.color: Commons.Color.accent; visible: cell.on }
            Rectangle { anchors.fill: parent; color: Qt.alpha(Commons.Color.foreground, 0.06) }
            Loader {
                id: scene
                anchors.fill: parent
                active: root.live
                asynchronous: true
                layer.enabled: true
                layer.smooth: true
                // The Loader sizes its item, so the scene sits one level down.
                sourceComponent: Item { Showcase {
                    transformOrigin: Item.TopLeft
                    scale: Math.min(frame.height / height, frame.width / width)
                    templateId: cell.modelData.id
                    aspectId: cell.modelData.aspect
                    doc: root.doc
                    palette: root.st.setup.palette; rows: root.st.rows; plugins: root.st.featured; landmarks: root.st.landmarks
                    texture: root.st.shot.texture; shotWidth: root.st.shot.shotWidth; shotHeight: root.st.shot.shotHeight
                    beforeTexture: root.st.beforeTexture; beforeWidth: root.st.beforeShot.shotWidth; beforeHeight: root.st.beforeShot.shotHeight
                    wallpaper: root.st.setup.wallpaper; font: root.st.setup.font; taken: root.st.taken
                } }
            }
        }
        Txt { id: name; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: cell.modelData.name; dim: !cell.on; font.weight: cell.on ? Font.Bold : Font.Normal; font.pixelSize: Commons.Style.font.bodySmall }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.st.template(cell.modelData.id) }
    }
}
