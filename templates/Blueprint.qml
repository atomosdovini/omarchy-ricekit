import QtQuick
import QtQuick.Shapes
import "../render"

// A drawing of the desktop. Dimensions are the capture's real pixels, and the
// numbered marks sit on what the compositor reported (or where the user put
// them), each one tied to its note by a leader line.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property real m: 46 + s.doc.pad * 40
    readonly property color ink: s.roles.ink
    readonly property color rule: s.roles.accent
    readonly property color soft: s.roles.soft
    readonly property var marks: s.doc.marks || s.landmarks
    readonly property bool side: s.wide

    // Drafting grid
    Canvas {
        id: grid
        anchors.fill: parent
        visible: !root.s.transparent
        opacity: root.s.roles.dark ? 0.10 : 0.13
        renderStrategy: Canvas.Immediate
        canvasSize: Qt.size(width, height)
        property color tone: root.rule
        onToneChanged: requestPaint()
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.strokeStyle = tone
            for (var i = 0; i * 20 <= width; i++) { c.globalAlpha = i % 5 ? 0.35 : 1; c.beginPath(); c.moveTo(i * 20 + 0.5, 0); c.lineTo(i * 20 + 0.5, height); c.stroke() }
            for (var j = 0; j * 20 <= height; j++) { c.globalAlpha = j % 5 ? 0.35 : 1; c.beginPath(); c.moveTo(0, j * 20 + 0.5); c.lineTo(width, j * 20 + 0.5); c.stroke() }
        }
    }

    readonly property real legendW: side ? width * 0.19 : width - m * 2
    Shot {
        id: shot
        s: root.s
        styled: false
        radius: 0
        edge: root.rule
        boxX: root.m + 34
        boxY: root.m + 40
        boxWidth: root.side ? root.width - boxX - root.legendW - root.m - 84 : root.width - boxX - root.m
        boxHeight: root.side ? root.height - boxY - root.m - 96 : root.height * (root.s.tall ? 0.40 : 0.46)
    }

    // Dimension lines
    component Dim: Item {
        id: dim
        property string text
        property bool upright: false
        readonly property real len: upright ? height : width
        Rectangle { color: root.rule; width: dim.upright ? 1.5 : (dim.width - num.implicitWidth) / 2 - 14; height: dim.upright ? (dim.height - num.implicitWidth) / 2 - 14 : 1.5 }
        Rectangle { color: root.rule; width: dim.upright ? 1.5 : (dim.width - num.implicitWidth) / 2 - 14; height: dim.upright ? (dim.height - num.implicitWidth) / 2 - 14 : 1.5; anchors.right: dim.upright ? undefined : parent.right; anchors.bottom: dim.upright ? parent.bottom : undefined }
        Repeater { model: 2; Rectangle { required property int index; color: root.rule; width: dim.upright ? 17 : 1.5; height: dim.upright ? 1.5 : 17; x: dim.upright ? -8 : (index ? dim.width - 1.5 : 0); y: dim.upright ? (index ? dim.height - 1.5 : 0) : -8 } }
        Label { id: num; s: root.s; size: 20; color: root.rule; text: dim.text; anchors.centerIn: parent; rotation: dim.upright ? -90 : 0; elide: Text.ElideNone }
    }
    Dim { x: shot.x; y: shot.y - 28; width: shot.width; height: 1; text: root.s.shotWidth + " px" }
    Dim { x: shot.x - 28; y: shot.y; width: 1; height: shot.height; upright: true; text: root.s.shotHeight + " px" }

    // Registration corners
    Repeater {
        model: 4
        Item {
            required property int index
            x: index % 2 ? root.width - 26 : 26; y: index > 1 ? root.height - 26 : 26
            Rectangle { width: 22; height: 1.5; x: -11; color: root.soft }
            Rectangle { width: 1.5; height: 22; y: -11; color: root.soft }
        }
    }

    // Notes, each beside its mark where there is room.
    readonly property real noteH: 74
    readonly property real rowH: Math.max(52, Math.min(118, (block.y - shot.y - shot.height - 86) / Math.max(1, marks.length)))
    readonly property real noteX: side ? width - m - legendW : m
    readonly property var noteY: s.spread(marks.map(function (k) { return shot.y + k.y * shot.height }), noteH, shot.y - 8, shot.y + shot.height + 8)
    Repeater {
        model: root.marks
        Item {
            id: note
            required property var modelData
            required property int index
            readonly property real px: shot.x + modelData.x * shot.width
            readonly property real py: shot.y + modelData.y * shot.height
            readonly property real ny: root.side ? (root.noteY[index] || 0) : shot.y + shot.height + 50 + index * root.rowH
            readonly property real nx: root.side ? root.noteX : root.m
            anchors.fill: parent

            Shape {
                anchors.fill: parent
                visible: root.side
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.rule; strokeWidth: 1.6
                    startX: note.px + 17; startY: note.py
                    PathLine { x: shot.x + shot.width + 18 + (root.marks.length - note.index) * 9; y: note.py }
                    PathLine { x: root.noteX - 34 + 0; y: note.ny + 22 }
                    PathLine { x: root.noteX - 10; y: note.ny + 22 }
                }
            }
            Rectangle {
                x: note.px - 17; y: note.py - 17; width: 34; height: 34; radius: 17
                color: root.rule
                border.width: 3; border.color: root.s.roles.ground
                Label { s: root.s; anchors.centerIn: parent; size: 19; font.weight: Font.Bold; color: root.s.readable(root.s.roles.ground, root.rule, 4.5); text: note.index + 1 }
            }
            // Under a tall drawing the notes become a ruled schedule.
            Item {
                visible: !root.side
                x: note.nx; y: note.ny
                width: root.legendW; height: root.rowH
                Rectangle { width: parent.width; height: 1.5; color: root.rule; opacity: 0.45 }
                Label { s: root.s; size: 25; color: root.rule; text: note.index + 1; anchors.verticalCenter: parent.verticalCenter }
                Label { s: root.s; size: 25; color: root.soft; x: 56; text: note.modelData.label; anchors.verticalCenter: parent.verticalCenter }
                Label { s: root.s; size: 29; font.weight: Font.Medium; anchors.right: parent.right; text: note.modelData.value; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width * 0.6) }
            }
            Column {
                visible: root.side
                x: note.nx; y: note.ny
                width: root.legendW
                spacing: 2
                Label { s: root.s; size: 18; color: root.rule; text: (note.index + 1) + "  " + note.modelData.label; width: parent.width }
                Label { s: root.s; size: 24; font.weight: Font.Medium; text: note.modelData.value; width: parent.width }
            }
        }
    }

    // Title block, as on any drawing: ruled cells along the foot.
    Rectangle {
        id: block
        readonly property var cells: [{ label: "Drawing", value: root.s.title }].concat(root.s.without(["theme", "bar", "terminal"]).slice(0, root.side ? 4 : 3), root.s.doc.author ? [{ label: "Drawn by", value: root.s.doc.author }] : [])
        // The last cell holds the colors and the credit, when there are any.
        readonly property int count: cells.length + (root.s.doc.showPalette || root.s.doc.credit ? 1 : 0)
        x: root.side ? shot.x : root.m
        width: root.width - x - root.m
        height: root.side ? 74 : 150
        y: root.height - root.m * 0.8 - height
        color: root.s.transparent ? "transparent" : root.s.roles.ground
        border.width: 1.5
        border.color: root.rule
        Flow {
            anchors.fill: parent
            readonly property int columns: root.side ? block.count : Math.min(3, block.count)
            readonly property int lines: Math.ceil(block.count / columns)
            Repeater {
                model: block.cells.concat(block.count > block.cells.length ? [{ label: "", value: "" }] : [])
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool last: index === block.cells.length
                    width: Math.floor(block.width / parent.columns) * (index === block.count - 1 ? parent.columns - index % parent.columns : 1)
                    height: block.height / parent.lines
                    Rectangle { width: 1.5; height: parent.height; color: root.rule; visible: cell.index % cell.parent.columns > 0 }
                    Rectangle { height: 1.5; width: parent.width; color: root.rule; visible: cell.index >= cell.parent.columns }
                    Column {
                        x: 18; width: parent.width - 30; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        visible: !cell.last
                        Label { s: root.s; size: 17; color: root.soft; text: cell.modelData.label; width: parent.width }
                        Label { s: root.s; size: 21; text: cell.modelData.value; width: parent.width; font.weight: Font.Medium }
                    }
                    Grains { visible: cell.last && root.s.doc.showPalette; s: root.s; size: 34; x: 18; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: root.s.doc.credit ? -12 : 0 }
                    Credit { visible: cell.last && root.s.doc.credit; s: root.s; size: 16; showAuthor: false; x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 7 }
                }
            }
        }
    }
}
