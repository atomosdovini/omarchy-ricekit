import QtQuick
import qs.Commons as Commons
import "../models/Geometry.js" as Geometry

// Covers private parts and crops, on the whole capture. What is covered here
// is baked into the texture every template draws from.
Item {
    id: root
    required property var st
    required property var shot
    property string tool: "solid"
    property int selected: -1
    // "Before" only exists in the template that shows it.
    readonly property bool before: target === "before" && st.doc.template === "compare" && st.beforeUrl !== ""
    onBeforeChanged: { selected = -1; if (before && tool === "crop") tool = "solid" }
    property string target: "after"
    readonly property var source: before ? st.beforeShot : shot
    readonly property string key: before ? "beforeRedactions" : "redactions"
    readonly property var list: st.doc[key]
    readonly property var crop: st.doc.crop || ({ x: 0, y: 0, w: 1, h: 1 })
    readonly property bool cropping: tool === "crop" && !before
    signal finished()

    function put(l) { st.set(key, l) }
    function change(i, r) { var l = list.slice(); l[i] = Object.assign({}, l[i], r); put(l) }
    function remove(i) { if (i < 0) return; put(list.filter(function (_, k) { return k !== i })); selected = -1 }

    Row {
        id: bar
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Commons.Style.space(8)
        height: Commons.Style.space(30)
        Choice { visible: root.st.beforeUrl !== "" && root.st.doc.template === "compare"; value: root.target; options: [{ id: "before", label: "Before" }, { id: "after", label: "After" }]; onPicked: function (id) { root.selected = -1; root.target = id } }
        Choice {
            label: "Tool"; value: root.tool
            options: [{ id: "solid", label: "Cover" }, { id: "pixel", label: "Pixelate" }, { id: "blur", label: "Blur" }].concat(root.before ? [] : [{ id: "crop", label: "Crop" }])
            onPicked: function (id) { root.tool = id; if (id !== "crop" && root.selected >= 0) root.change(root.selected, { kind: id }) }
        }
        Btn { visible: root.cropping; text: "Whole picture"; enabled: root.st.doc.crop !== null; onPressed: root.st.set("crop", null) }
        Btn { visible: !root.cropping; text: "Clear all"; enabled: root.list.length > 0; onPressed: { root.selected = -1; root.put([]) } }
        Btn { primary: true; text: "Done"; onPressed: root.finished() }
    }

    Item {
        id: board
        readonly property var fit: Geometry.contain(root.source.fullWidth, root.source.fullHeight, parent.width, parent.height - bar.height - hint.height - 34)
        width: fit.w; height: fit.h
        anchors.horizontalCenter: parent.horizontalCenter
        y: bar.height + 16 + (parent.height - bar.height - hint.height - 34 - height) / 2

        ShaderEffectSource { anchors.fill: parent; sourceItem: root.source.board; live: true; mipmap: true; smooth: true; textureSize: Qt.size(root.source.fullWidth, root.source.fullHeight) }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            property real sx; property real sy
            onPressed: function (e) { sx = e.x / width; sy = e.y / height; root.selected = -1; draft.area = { x: sx, y: sy, w: 0, h: 0 } }
            onPositionChanged: function (e) { draft.area = Geometry.unitRect(sx, sy, e.x / width, e.y / height) }
            onReleased: {
                var a = draft.area
                draft.area = null
                if (!a || a.w * width < 6 || a.h * height < 6) return
                if (root.cropping) { if (a.w * root.source.fullWidth >= 64 && a.h * root.source.fullHeight >= 64) root.st.set("crop", a); return }
                root.put(root.list.concat([{ x: a.x, y: a.y, w: a.w, h: a.h, kind: root.tool, color: "#101114" }]))
                root.selected = root.list.length - 1
            }
        }
        Rectangle {
            id: draft
            property var area: null
            visible: area !== null
            x: area ? area.x * board.width : 0; y: area ? area.y * board.height : 0
            width: area ? area.w * board.width : 0; height: area ? area.h * board.height : 0
            color: Qt.alpha(Commons.Color.accent, 0.25); border.width: 2; border.color: Commons.Color.accent
        }

        component Box: Item {
            id: box
            property var area
            property bool chosenOne: false
            signal changed(var r)
            signal chosen()
            x: area.x * board.width; y: area.y * board.height; width: area.w * board.width; height: area.h * board.height
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: box.chosenOne ? 2 : 1; border.color: box.chosenOne ? Commons.Color.accent : Qt.alpha("#ffffff", 0.6) }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.SizeAllCursor; preventStealing: true
                property point grip
                onPressed: function (e) { box.chosen(); grip = Qt.point(e.x, e.y) }
                onPositionChanged: function (e) {
                    box.changed({ x: Geometry.clamp((box.x + e.x - grip.x) / board.width, 0, 1 - box.area.w), y: Geometry.clamp((box.y + e.y - grip.y) / board.height, 0, 1 - box.area.h), w: box.area.w, h: box.area.h })
                }
            }
            Repeater {
                model: box.chosenOne ? 4 : 0
                Rectangle {
                    id: corner
                    required property int index
                    readonly property bool atRight: index % 2 === 1
                    readonly property bool atBottom: index > 1
                    x: (atRight ? box.width : 0) - 6; y: (atBottom ? box.height : 0) - 6
                    width: 12; height: 12; radius: 6; color: "#ffffff"; border.width: 2; border.color: Commons.Color.accent
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -6; preventStealing: true
                        cursorShape: corner.atRight === corner.atBottom ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                        onPositionChanged: function (e) {
                            var p = mapToItem(board, e.x, e.y), a = box.area
                            var r = Geometry.unitRect(p.x / board.width, p.y / board.height, corner.atRight ? a.x : a.x + a.w, corner.atBottom ? a.y : a.y + a.h)
                            if (r.w * board.width > 10 && r.h * board.height > 10 && (r.x === a.x || r.x + r.w - a.x - a.w < 1e-6) && (r.y === a.y || r.y + r.h - a.y - a.h < 1e-6)) box.changed(r)
                        }
                    }
                }
            }
        }
        Repeater {
            model: root.cropping ? 0 : root.list.length
            Box {
                required property int index
                area: root.list[index] || ({ x: 0, y: 0, w: 0, h: 0 })
                chosenOne: root.selected === index
                onChosen: root.selected = index
                onChanged: function (r) { root.change(index, r) }
            }
        }
        // Outside the crop
        Item {
            anchors.fill: parent; visible: root.cropping && root.st.doc.crop !== null
            readonly property color dark: "#b0000000"
            Rectangle { color: parent.dark; width: parent.width; height: root.crop.y * parent.height }
            Rectangle { color: parent.dark; width: parent.width; y: (root.crop.y + root.crop.h) * parent.height; height: parent.height - y }
            Rectangle { color: parent.dark; y: root.crop.y * parent.height; height: root.crop.h * parent.height; width: root.crop.x * parent.width }
            Rectangle { color: parent.dark; y: root.crop.y * parent.height; height: root.crop.h * parent.height; x: (root.crop.x + root.crop.w) * parent.width; width: parent.width - x }
            Box { area: root.crop; chosenOne: true; onChanged: function (r) { root.st.set("crop", r) } }
        }
    }
    Txt {
        id: hint
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width: Math.min(implicitWidth, parent.width); wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
        dim: true
        text: root.cropping ? "Drag to choose the part to keep."
            : root.selected >= 0 ? "Drag to move it. Delete removes it."
            : root.tool === "solid" ? "Drag over anything private. A solid cover is the only one nobody can undo."
            : "Drag over anything private. For passwords, names and addresses use Cover: short text can be guessed from pixels or blur."
    }
}
