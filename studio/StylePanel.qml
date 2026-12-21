import QtQuick
import qs.Commons as Commons
import "../models/Doc.js" as Doc
import "../models/Palette.js" as Palette

Scroll {
    id: root
    required property var st
    readonly property var d: st.doc
    readonly property bool framed: ["studio", "minimal", "cinema", "terminal", "magazine", "compare", "bento"].indexOf(d.template) >= 0
    property bool more: false

    Section {
        title: "Before"
        visible: root.d.template === "compare"
        Flow {
            width: parent.width; spacing: 6
            Btn { text: "Choose picture"; onPressed: root.st.pickBefore() }
            Btn { visible: root.st.store.held !== "" && root.st.beforeUrl !== root.st.store.held; text: "Use kept capture"; onPressed: root.st.putBefore(root.st.store.held) }
            Btn { visible: root.st.beforeUrl !== ""; text: "Swap"; onPressed: root.st.swap() }
        }
        Txt { width: parent.width; dim: true; wrapMode: Text.WordWrap; visible: root.st.beforeUrl === ""; text: "To compare two themes: keep this capture, change theme, open RiceKit again." }
        Btn { text: root.st.store.held ? "Replace kept capture" : "Keep this capture as “before”"; onPressed: root.st.hold() }
        Btn { visible: root.st.store.held !== ""; quiet: true; text: "Delete kept capture"; onPressed: root.st.forget() }
        Choice { width: parent.width; label: "Seam"; value: root.d.seamMode; options: [{ id: "slant", label: "Slant" }, { id: "vertical", label: "Upright" }, { id: "horizontal", label: "Level" }, { id: "side", label: "Side by side" }]; onPicked: function (id) { root.st.set("seamMode", id) } }
        Slide { visible: root.d.seamMode !== "side"; label: "Position"; value: root.d.seam; from: 0.1; to: 0.9; onMoved: function (v) { root.st.set("seam", v) } }
        Row {
            width: parent.width; spacing: 6
            Entry { width: parent.width / 2 - 3; value: root.d.labelA; label: "Left label"; placeholderText: "Left label"; onEdited: function (t) { root.st.set("labelA", t) } }
            Entry { width: parent.width / 2 - 3; value: root.d.labelB; label: "Right label"; placeholderText: "Right label"; onEdited: function (t) { root.st.set("labelB", t) } }
        }
    }

    Section {
        title: "Marks"
        visible: root.d.template === "blueprint"
        trailing: [
            Btn { quiet: true; text: "Reset"; visible: root.d.marks !== null; onPressed: root.st.set("marks", null) },
            Btn { quiet: true; icon: "󰐕"; tip: "Add a mark"; enabled: root.st.marks.length < 6; onPressed: root.st.addMark() }
        ]
        Txt { width: parent.width; dim: true; wrapMode: Text.WordWrap; text: "Drag the numbers on the picture to move them." }
        Repeater {
            model: root.st.marks.length
            Row {
                id: line
                required property int index
                readonly property var mark: root.st.marks[index] || ({ label: "", value: "" })
                width: parent.width; spacing: 4
                Txt { width: 16; text: root.st.markNumber(line.index) || "–"; dim: true; anchors.verticalCenter: parent.verticalCenter }
                Entry { width: (parent.width - 60) * 0.42; value: line.mark.label; label: "Mark label"; onEdited: function (t) { root.st.editMark(line.index, { label: t }) } }
                Entry { width: (parent.width - 60) * 0.58; value: line.mark.value; label: "Mark value"; onEdited: function (t) { root.st.editMark(line.index, { value: t }) } }
                Btn { quiet: true; icon: "󰅖"; tip: "Remove"; onPressed: root.st.dropMark(line.index) }
            }
        }
    }

    Section {
        title: "Background"
        Choice {
            width: parent.width; label: "Background"; value: root.d.background
            options: [{ id: "auto", label: "Auto" }, { id: "wallpaper", label: "Wallpaper" }, { id: "color", label: "Color" }, { id: "gradient", label: "Gradient" }, { id: "image", label: "Picture" }, { id: "none", label: "None" }]
            onPicked: function (id) { root.st.background(id) }
        }
        Colors { visible: root.d.background === "color" || root.d.background === "gradient"; label: "Color"; swatches: root.st.swatches; value: root.d.color; onPicked: function (c) { root.st.set("color", c) } }
        Colors { visible: root.d.background === "gradient"; label: "Second color"; swatches: root.st.swatches; value: root.d.color2; onPicked: function (c) { root.st.set("color2", c) } }
        Txt { visible: root.d.background === "none"; width: parent.width; dim: true; wrapMode: Text.WordWrap; text: root.d.format === "jpg" ? "JPEG has no transparency. Choose PNG or WebP under Share." : "The page is transparent." }
    }

    Section {
        title: "Frame"
        Slide { label: "Margin"; value: root.d.pad; onMoved: function (v) { root.st.set("pad", v) } }
        Slide { visible: root.framed; label: "Corners"; value: root.d.radius; initial: 0.35; onMoved: function (v) { root.st.set("radius", v) } }
        Slide { label: "Shadow"; value: root.d.shadow; initial: 0.55; onMoved: function (v) { root.st.set("shadow", v) } }
        Slide { visible: root.framed; label: "Border"; value: root.d.border; initial: 0; onMoved: function (v) { root.st.set("border", v) } }
        Colors { visible: root.framed && root.d.border > 0; label: "Border color"; swatches: root.st.swatches; value: root.d.borderColor; onPicked: function (c) { root.st.set("borderColor", c) } }
        Slide { visible: root.d.template === "cinema"; label: "Tilt"; value: root.d.tilt; onMoved: function (v) { root.st.set("tilt", v) } }
        Btn { quiet: true; text: root.more ? "Fewer controls" : "More controls"; onPressed: root.more = !root.more }
        Column {
            visible: root.more; width: parent.width; spacing: parent.spacing
            Slide { label: "Softness"; value: root.d.soft; onMoved: function (v) { root.st.set("soft", v) } }
            Slide { label: "Size"; from: 0.6; to: 1; initial: 1; value: Math.min(1, root.d.shotScale); shown: Math.round(value * 100); onMoved: function (v) { root.st.set("shotScale", v) } }
            Slide { label: "Left, right"; value: root.d.alignX; onMoved: function (v) { root.st.set("alignX", v) } }
            Slide { label: "Up, down"; value: root.d.alignY; onMoved: function (v) { root.st.set("alignY", v) } }
        }
    }

    Section {
        title: "Text"
        Entry { width: parent.width; value: root.d.font; placeholderText: "Font: " + root.st.setup.font; label: "Font"; onEdited: function (t) { root.st.set("font", t.trim()) } }
        Slide { label: "Size"; from: 0.6; to: 1.4; initial: 1; value: root.d.textScale; shown: Math.round(value * 100); onMoved: function (v) { root.st.set("textScale", v) } }
        Colors { label: "Text color"; swatches: root.st.swatches; value: root.d.ink; onPicked: function (c) { root.st.set("ink", c) } }
    }

    Section {
        title: "Show"
        SwitchRow { label: "Theme colors"; on: root.d.showPalette; onToggled: root.st.set("showPalette", !root.d.showPalette) }
        SwitchRow { label: "Setup details"; on: root.d.showMeta; onToggled: root.st.set("showMeta", !root.d.showMeta) }
        SwitchRow { label: "RiceKit credit"; on: root.d.credit; onToggled: root.st.set("credit", !root.d.credit) }
    }

    Section {
        title: "Presets"
        Flow {
            width: parent.width; spacing: 4
            Repeater {
                model: root.st.store.presets
                Row {
                    id: preset
                    required property var modelData
                    spacing: 1
                    Btn { text: preset.modelData.name; onPressed: root.st.usePreset(preset.modelData) }
                    Btn { icon: "󰅖"; quiet: true; tip: "Delete preset"; onPressed: root.st.store.dropPreset(preset.modelData.name) }
                }
            }
        }
        Row {
            width: parent.width; spacing: 6
            Entry { id: presetName; width: parent.width - save.width - 6; placeholderText: "Name this style"; maximumLength: 40; onAccepted: save.pressed() }
            Btn { id: save; text: "Save"; enabled: presetName.text.trim() !== ""; onPressed: { root.st.store.savePreset(presetName.text, root.d); presetName.text = ""; root.st.sink() } }
        }
        Btn { quiet: true; text: "Restore defaults"; onPressed: root.st.restyle() }
    }
}
