import QtQuick
import Quickshell
import qs.Commons as Commons
import "../models/Doc.js" as Doc
import "../models/Fields.js" as Fields
import "../models/Geometry.js" as Geometry
import "../models/Palette.js" as Palette
import "../models/Share.js" as Share
import "../models/SetupFile.js" as SetupFile
import "../render"
import "../services"

// The studio: the picture in the middle, templates under it, controls beside
// it. Holds the document; panels ask it for changes and never edit state.
FocusScope {
    id: st

    required property var session
    required property var setup
    required property var store
    property string helpers
    property string version
    property bool locked: false
    readonly property string captureUrl: doc.capture
    readonly property string beforeUrl: doc.before
    property date taken: new Date()
    signal quit()
    signal recapture(string mode, string arg)
    signal rendered(int ms)

    // Document and history
    property var doc: Doc.defaults()
    property var past: []
    property var future: []
    property string lastKey: ""
    property real lastTime: 0

    function set(key, value) { var c = {}; c[key] = value; apply(c, key) }
    // Changes to the same control in quick succession are one step.
    function apply(changes, key) {
        var now = Date.now()
        if (!key || key !== lastKey || now - lastTime > 700) past = past.concat([doc]).slice(-100)
        lastKey = key || ""; lastTime = now
        future = []
        doc = Object.assign({}, doc, changes)
    }
    function undo() { if (!past.length) return; future = future.concat([doc]); doc = past[past.length - 1]; past = past.slice(0, -1); lastKey = "" }
    function redo() { if (!future.length) return; past = past.concat([doc]); doc = future[future.length - 1]; future = future.slice(0, -1); lastKey = "" }

    // A new capture starts clean, in one step: until it exists, the old picture
    // keeps its covers.
    function take(url, live) {
        doc = Object.assign({}, doc, { capture: url, live: live ? url : "", redactions: [], crop: null })
        past = []; future = []; lastKey = ""
    }
    // Lets go of every picture, history included.
    function empty() {
        doc = Object.assign({}, doc, { capture: "", before: "", live: "", redactions: [], beforeRedactions: [], crop: null })
        past = []; future = []; lastKey = ""
    }
    function putBefore(url) { if (url !== beforeUrl) apply({ before: url, beforeRedactions: [] }) }

    // What the document says about this desktop
    readonly property var allRows: Fields.rows(setup.found, doc.fields, doc.order)
    readonly property var byId: { var m = {}; allRows.forEach(function (r) { m[r.id] = r }); return m }
    readonly property var rows: Fields.shown(allRows)
    readonly property var hardware: { var m = {}; Fields.SPEC.forEach(function (s) { if (s.hardware) m[s.id] = true }); return m }
    // Kept apart from the values, so typing in a field never rebuilds the list.
    property var fieldOrder: Fields.rows({}, {}, doc.order).map(function (r) { return r.id })
    readonly property var plugins: Fields.plugins(setup.raw, doc.plugins, setup.checked)
    readonly property var pluginIds: Fields.plugins(setup.raw, {}, {}).map(function (p) { return p.id })
    readonly property var pluginById: { var m = {}; plugins.forEach(function (p) { m[p.id] = p }); return m }
    readonly property var featured: plugins.filter(function (p) { return p.on })
    readonly property var unverified: { var out = []; featured.forEach(function (p) { if (!p.url && p.origin && out.indexOf(p.origin) < 0) out.push(p.origin) }); return out }
    readonly property var landmarks: { var v = {}; allRows.forEach(function (r) { v[r.id] = r.value }); return imported ? [] : Fields.landmarks(setup.raw, v) }
    readonly property var marks: doc.marks || landmarks
    readonly property var swatches: Palette.swatches(setup.palette)
    readonly property var pixels: scene.pixels
    readonly property bool imported: doc.live === "" || doc.live !== doc.capture

    function field(id, change) { var f = Object.assign({}, doc.fields); f[id] = Object.assign({}, f[id], change); return f }
    function editField(id, text) { apply({ fields: field(id, { v: text }) }, "field " + id) }
    function showField(id, on) { set("fields", field(id, { on: on })) }
    function resetField(id) { var f = field(id, {}); delete f[id].v; set("fields", f) }
    function moveField(id, by) {
        var o = fieldOrder.slice(), i = o.indexOf(id), j = i + by
        while (j >= 0 && j < o.length && !!hardware[o[j]] !== !!hardware[id]) j += by
        if (j < 0 || j >= o.length) return
        o.splice(i, 1); o.splice(j, 0, id)
        set("order", o)
    }
    function showPlugin(id, on) { var p = Object.assign({}, doc.plugins); p[id] = on; set("plugins", p) }
    function editMark(i, change) { var m = Doc.clone(marks); m[i] = Object.assign(m[i], change); apply({ marks: m }, "mark " + i + Object.keys(change).join()) }
    function dropMark(i) { set("marks", marks.filter(function (_, k) { return k !== i })) }
    function addMark() { set("marks", Doc.clone(marks).concat([Object.assign({ kind: "user", label: "Label", value: "Name" }, Geometry.outOfCrop({ x: 0.5, y: 0.5 }, doc.crop))])) }
    // The number a mark has on the drawing, or nothing when a crop cut it away.
    function markNumber(i) { var n = 0; for (var k = 0; k <= i; k++) if (marks[k] && Geometry.inCrop(marks[k], doc.crop)) n++; return marks[i] && Geometry.inCrop(marks[i], doc.crop) ? n : 0 }

    // A template brings its own shape along, unless the user picked another.
    function template(id) {
        if (id === doc.template || !Doc.known(id)) return
        var c = { template: id }
        if (doc.aspect === Doc.template(doc.template).aspect) c.aspect = Doc.template(id).aspect
        if (id === "compare" && !beforeUrl && store.held) { c.before = store.held; c.beforeRedactions = [] }
        apply(c)
    }
    function stepTemplate(d) { var t = Doc.TEMPLATES, i = t.findIndex(function (x) { return x.id === doc.template }); template(t[(i + d + t.length) % t.length].id) }
    function stepAspect(d) { var a = aspects, i = a.findIndex(function (x) { return x.id === doc.aspect }); set("aspect", a[(i + d + a.length) % a.length].id) }
    readonly property var aspects: [{ id: "16:9" }, { id: "1:1" }, { id: "4:5" }, { id: "9:16" }, { id: "original", label: "Original" }].concat(
        moreShapes || ["16:10", "4:3", "21:9", "card", "custom"].indexOf(doc.aspect) >= 0 ? [{ id: "16:10" }, { id: "4:3" }, { id: "21:9" }, { id: "card", label: "Card" }, { id: "custom", label: "Custom" }] : [])
    property bool moreShapes: false

    function background(id) {
        if (id === "image") return picker.show("picture", "Choose a background", function (url) { session.grab("file", session.path(url), function (u) { apply({ background: "image", image: u }) }) })
        var c = { background: id }
        if ((id === "color" || id === "gradient") && !doc.color) c.color = setup.palette.accent
        apply(c)
    }
    function usePreset(p) { apply(Doc.pick(Doc.restore(p.style, Doc.STYLE_KEYS), Doc.STYLE_KEYS)) }
    function restyle() { var d = Doc.pick(Doc.defaults(), Doc.STYLE_KEYS); delete d.template; d.aspect = Doc.template(doc.template).aspect; apply(d) }

    // Pictures
    function pickBefore() { picker.show("picture", "Choose the “before” picture", function (url) { session.grab("file", session.path(url), putBefore) }) }
    function pickPicture() { picker.show("picture", "Open a picture of a desktop", function (url) { recapture("file", session.path(url)) }) }
    function hold() { session.hold(captureUrl, function (url) {
        // The same file with a new picture in it has to be read again.
        if (beforeUrl === url) { doc = Object.assign({}, doc, { before: "", beforeRedactions: [] }); doc = Object.assign({}, doc, { before: url }); past = []; future = [] }
        store.held = url; toast.say("Kept. Change your theme, then open Before & After") }) }
    function forget() { session.forget(function () { if (beforeUrl === store.held) putBefore(""); store.held = ""; toast.say("Deleted") }) }
    function swap() { apply({ capture: beforeUrl, before: captureUrl, redactions: doc.beforeRedactions, beforeRedactions: doc.redactions, crop: null }) }
    function pickFolder() { picker.show("folder", "Where should pictures go?", function (url) { set("folder", session.path(url)) }) }

    // Text and setup files
    property bool postEdited: false
    property string postDraft: ""
    readonly property var shared: ({ title: doc.title || (byId.theme && byId.theme.value ? byId.theme.value + " on Omarchy" : "My Omarchy setup"), author: doc.author, note: doc.note, rows: rows, plugins: featured, palette: setup.palette, themeUrl: doc.themeUrl, wallpaperUrl: doc.wallpaperUrl, credit: doc.credit, version: version })
    readonly property string postText: Share.compose(doc.textFormat, shared)
    function copy(text) { Quickshell.execDetached(["wl-copy", "--", text]) }
    function copyText(text) { copy(text); toast.say("Text copied") }
    function checkLinks() { var n = unverified.length; setup.check(unverified, function (ok) { toast.say(ok === n ? "All links are public" : ok + " of " + n + " links are public. The rest stay out") }) }
    function saveSetup() {
        var name = Geometry.fileName(byId.theme.value, new Date(), "ricekit.json")
        writer.ask([helpers + "/export.sh", "text", doc.folder, name], function (r) { if (r.path) toast.say("Setup file saved", r.path); else toast.fail(r.error) }, JSON.stringify(SetupFile.build(shared), null, 2) + "\n")
    }
    function pickSetup() { picker.show("setup", "Open a setup file", function (url) { reader.open(session.path(url)) }) }

    // Export
    property bool working: false
    // Grabs are measured in logical pixels, so a scaled screen would inflate them.
    // Rounding up leaves at most a pixel or two, which the helper trims.
    property real density: 1
    readonly property string wanted: pixels.w + "x" + pixels.h
    property string lastPath: ""
    function render(then) {
        if (locked || working || !shot.ready || !scene.ready) return
        if (doc.template === "compare" && !beforeTexture) return toast.fail("Choose a “before” picture first")
        working = true
        var t0 = Date.now(), alpha = scene.transparent, frame = session.frame()
        // QImage picks the format from the name: a plain PPM is written at once,
        // and ImageMagick compresses it without holding up the studio.
        var file = frame + (alpha || !magick ? ".png" : ".ppm")
        var ok = scene.grabToImage(function (grab) {
            // Locked while the picture was being drawn: it goes nowhere.
            if (locked) { working = false; return }
            if (!grab.saveToFile(file)) { working = false; toast.fail("The picture could not be written. Check the free space in memory."); return }
            then(file, t0)
        }, Qt.size(Math.ceil(pixels.w / density), Math.ceil(pixels.h / density)))
        if (!ok) { working = false; toast.fail("The picture could not be drawn.") }
    }
    property bool magick: true
    // In a session of its own the helper outlives the studio: closing right
    // after an export neither loses the file nor the clipboard.
    function deliver(argv, callback) {
        if (exporter.ask(["setsid", "-f", "-w", helpers + "/export.sh"].concat(argv), callback)) return
        working = false
        toast.fail("RiceKit is still busy. Try again.")
    }
    function save() {
        render(function (file, t0) {
            var format = magick ? doc.format : "png"
            var name = Geometry.fileName(byId.theme.value, new Date(), format)
            deliver(["save", file, doc.folder, name, format, wanted], function (r) {
                working = false
                if (!r.path) return toast.fail(r.error)
                lastPath = r.path
                store.save(doc)
                flash.restart()
                toast.say("Saved  " + pixels.w + " × " + pixels.h + "  " + (r.bytes / 1e6).toFixed(1) + " MB", r.path)
                rendered(Date.now() - t0)
            })
        })
    }
    function copyPicture() {
        render(function (file, t0) {
            deliver(["copy", file, wanted], function (r) {
                working = false
                if (r.error) return toast.fail(r.error)
                flash.restart()
                toast.say("Copied. Paste it anywhere")
                rendered(Date.now() - t0)
            })
        })
    }
    function reveal(path) { Quickshell.execDetached(["xdg-open", path.replace(/\/[^\/]*$/, "")]); quit() }

    Job { id: exporter }
    Job { id: writer }
    Job { id: probe; Component.onCompleted: start(["sh", "-c", "command -v magick"], function (o) { st.magick = o.trim() !== "" }) }
    Job {
        id: reader
        // One byte past the limit is enough to know the file is too big.
        function open(path) {
            start(["head", "-c", String(SetupFile.MAX_BYTES + 1), "--", path], function (text) {
                var r = SetupFile.parse(text)
                if (!r.ok) return toast.fail(r.error)
                theirs.theirs = r.setup
                st.view = "setup"
            })
        }
    }

    // Views and keys
    property string view: "page" // page, picture or setup
    property string tab: "style"
    property bool bare: false
    property bool help: false
    function sink() { keys.forceActiveFocus() }
    function typing() { var f = st.Window.activeFocusItem; return !!f && f.cursorPosition !== undefined }
    function back() {
        if (help) help = false
        else if (captures.visible) captures.visible = false
        else if (picker.visible) picker.finish("")
        else if (typing()) sink()
        else if (view !== "page") { view = "page"; sink() }
        else if (bare) bare = false
        else quit()
    }
    Item { id: keys; focus: true }
    Keys.onPressed: function (e) {
        var ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier
        e.accepted = true
        if (e.key === Qt.Key_Escape) return back()
        if (picker.visible || help) { e.accepted = false; if (help) help = false; return }
        if (ctrl && e.key === Qt.Key_S) return save()
        if (typing()) { e.accepted = false; return }
        if (ctrl) {
            if (e.key === Qt.Key_C) return copyPicture()
            if (e.key === Qt.Key_Z) return shift ? redo() : undo()
            if (e.key === Qt.Key_Y) return redo()
            if (e.key === Qt.Key_R) return recapture("monitor", "")
            if (e.key === Qt.Key_E) { view = view === "picture" ? "page" : "picture"; return }
        } else if (e.key === Qt.Key_Question) { help = true; return }
        else if (view === "picture") {
            if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) return editor.remove(editor.selected)
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { view = "page"; return }
        } else if (view === "page") {
            if (e.key === Qt.Key_Left) return stepTemplate(-1)
            if (e.key === Qt.Key_Right) return stepTemplate(1)
            if (e.key === Qt.Key_Up) return stepAspect(-1)
            if (e.key === Qt.Key_Down) return stepAspect(1)
            if (e.key === Qt.Key_Space) { bare = !bare; return }
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) return save()
            if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { var t = Doc.TEMPLATES[e.key - Qt.Key_1]; if (t) template(t.id); return }
        }
        e.accepted = false
    }

    // The desktop, as captured
    readonly property alias shot: shot
    readonly property alias beforeShot: beforeShot
    readonly property var beforeTexture: beforeUrl !== "" && beforeShot.ready ? beforeShot.texture : null
    ShotSource { id: shot; source: st.captureUrl; redactions: st.doc.redactions; crop: st.doc.crop }
    ShotSource { id: beforeShot; source: st.beforeUrl; redactions: st.doc.beforeRedactions }

    // Hiding the window drops the baked textures. Bake them again on return.
    function redraw() { shot.refresh(); beforeShot.refresh() }

    // Layout
    readonly property bool narrow: width < 1000
    readonly property real gap: Commons.Style.space(20)
    property real shade: 0
    Rectangle { anchors.fill: parent; color: Commons.Color.background; opacity: st.shade }
    MouseArea { anchors.fill: parent; onPressed: st.sink() }

    Item {
        id: chrome
        anchors.fill: parent
        opacity: st.bare ? 0 : st.shade
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(150) } }

        Item {
            id: top
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: st.gap }
            height: Commons.Style.space(32)
            Row {
                spacing: 10; height: parent.height
                Mark { size: Commons.Style.space(22); color: Commons.Color.foreground; grain: Commons.Color.accent; anchors.verticalCenter: parent.verticalCenter }
                Txt { text: "RiceKit"; font.pixelSize: Commons.Style.font.heading; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                id: shapes
                visible: st.view === "page"
                x: st.narrow ? 0 : Math.max(130, (stage.x - top.x) + (stage.width - width) / 2)
                y: st.narrow ? parent.height + 10 : 2
                spacing: 4
                Choice { label: "Shape"; options: st.aspects; value: st.doc.aspect; onPicked: function (id) { st.set("aspect", id) } }
                Btn { visible: st.aspects.length < 10; quiet: true; text: "More"; implicitHeight: Commons.Style.space(26); onPressed: st.moreShapes = true }
                Entry { visible: st.doc.aspect === "custom"; width: Commons.Style.space(96); height: Commons.Style.space(26); value: st.doc.custom; placeholderText: "1500x500"; label: "Custom size"; color: text === "" || Geometry.customSize(text) ? Commons.Color.foreground : Commons.Color.urgent; onEdited: function (t) { st.set("custom", t) } }
            }
            Row {
                anchors.right: parent.right
                spacing: Commons.Style.space(6)
                Btn { quiet: true; icon: "󰕌"; tip: "Undo"; enabled: st.past.length > 0; onPressed: st.undo() }
                Btn { quiet: true; icon: "󰑎"; tip: "Redo"; enabled: st.future.length > 0; onPressed: st.redo() }
                Btn { quiet: true; icon: "󰌌"; tip: "Keyboard"; onPressed: st.help = true }
                Btn { icon: "󰄀"; text: st.narrow ? "" : "Capture"; tip: st.narrow ? "Capture" : ""; on: captures.visible; onPressed: captures.visible = !captures.visible }
                Btn { icon: "󰈉"; text: st.narrow ? "" : "Redact"; tip: st.narrow ? "Redact and crop" : ""; on: st.view === "picture"; onPressed: st.view = st.view === "picture" ? "page" : "picture" }
                Btn { icon: "󰆏"; text: "Copy"; enabled: !st.working; onPressed: st.copyPicture() }
                Btn { primary: true; icon: "󰇚"; text: st.working ? "Working…" : "Export"; enabled: !st.working; onPressed: st.save() }
            }
        }

        Column {
            id: side
            visible: st.view === "page"
            x: st.narrow ? st.gap : parent.width - width - st.gap
            y: st.narrow ? strip.y + strip.height + 10 : top.y + top.height + st.gap
            width: st.narrow ? parent.width - st.gap * 2 : Math.min(Commons.Style.space(320), parent.width * 0.29)
            height: parent.height - y - st.gap
            spacing: Commons.Style.space(14)
            Choice { id: tabs; width: parent.width; label: "Panel"; value: st.tab; options: [{ id: "style", label: "Style" }, { id: "details", label: "Details" }, { id: "share", label: "Share" }]; onPicked: function (id) { st.tab = id } }
            Loader {
                width: parent.width; height: parent.height - tabs.height - parent.spacing
                active: st.shade > 0.5
                sourceComponent: st.tab === "style" ? stylePanel : st.tab === "details" ? detailsPanel : sharePanel
            }
            Component { id: stylePanel; StylePanel { st: st_ } }
            Component { id: detailsPanel; DetailsPanel { st: st_ } }
            Component { id: sharePanel; SharePanel { st: st_ } }
        }

        Strip {
            id: strip
            visible: st.view === "page"
            st: st_
            x: st.gap
            width: st.narrow ? parent.width - st.gap * 2 : side.x - st.gap * 2
            height: Math.min(Commons.Style.space(112), st.height * 0.14)
            y: st.narrow ? st.height * 0.56 - height : parent.height - height - st.gap * 0.7
        }
    }
    readonly property alias st_: st

    // The picture
    Item {
        id: stage
        readonly property bool full: st.bare
        x: st.gap; width: full ? st.width - st.gap * 2 : strip.width
        y: full ? st.gap : top.y + top.height + st.gap + (st.narrow ? 34 : 0)
        height: full ? st.height - st.gap * 2 : strip.y - y - st.gap
        visible: st.view === "page"
        opacity: st.shade
        Item {
            id: holder
            readonly property real k: Math.min(stage.width / scene.width, stage.height / scene.height)
            width: scene.width * k; height: scene.height * k
            anchors.centerIn: parent
            opacity: 0
            Rectangle { anchors { fill: parent; margins: -1 } color: "transparent"; border.width: 1; border.color: Qt.alpha(Commons.Color.foreground, 0.12) }
            // Transparent pages show it
            Canvas {
                anchors.fill: parent; visible: scene.transparent; opacity: 0.10
                onVisibleChanged: requestPaint()
                onPaint: { var c = getContext("2d"); c.reset(); c.fillStyle = Commons.Color.foreground; for (var y = 0; y < height / 12; y++) for (var x = y % 2; x < width / 12; x += 2) c.fillRect(x * 12, y * 12, 12, 12) }
            }
            Showcase {
                id: scene
                transformOrigin: Item.TopLeft
                scale: holder.k
                doc: st.doc; palette: st.setup.palette; rows: st.rows; plugins: st.featured; landmarks: st.landmarks
                texture: shot.texture; shotWidth: shot.shotWidth; shotHeight: shot.shotHeight
                beforeTexture: st.beforeTexture; beforeWidth: beforeShot.shotWidth; beforeHeight: beforeShot.shotHeight
                wallpaper: st.setup.wallpaper; font: st.setup.font; taken: st.taken
                onTemplateIdChanged: if (st.shown) swapIn.restart()
            }
            // Handles over the picture, outside the scene so they are never exported.
            Item {
                id: tools
                width: scene.width; height: scene.height; scale: holder.k; transformOrigin: Item.TopLeft
                visible: scene.shotItem !== null && scene.shotItem !== undefined
                readonly property var at: scene.shotItem || ({ x: 0, y: 0, width: 1, height: 1 })
                Repeater {
                    model: st.doc.template === "blueprint" ? st.marks.length : 0
                    MouseArea {
                        id: handle
                        required property int index
                        readonly property var spot: st.marks[index] ? Geometry.inCrop(st.marks[index], st.doc.crop) : null
                        readonly property var mark: spot || ({ x: 0, y: 0 })
                        visible: spot !== null
                        x: tools.at.x + mark.x * tools.at.width - 26; y: tools.at.y + mark.y * tools.at.height - 26; width: 52; height: 52
                        cursorShape: Qt.SizeAllCursor; preventStealing: true; hoverEnabled: true
                        onPositionChanged: function (e) {
                            if (!pressed) return
                            var p = mapToItem(tools, e.x, e.y)
                            st.editMark(index, Geometry.outOfCrop({ x: Geometry.clamp((p.x - tools.at.x) / tools.at.width, 0.001, 0.999), y: Geometry.clamp((p.y - tools.at.y) / tools.at.height, 0.001, 0.999) }, st.doc.crop))
                        }
                        Rectangle { anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: "transparent"; border.width: 3; border.color: Commons.Color.accent; visible: handle.containsMouse || handle.pressed }
                    }
                }
                MouseArea {
                    visible: st.doc.template === "compare" && st.beforeTexture === null
                    x: tools.at.x; y: tools.at.y; width: tools.at.width / 2; height: tools.at.height
                    cursorShape: Qt.PointingHandCursor
                    onClicked: st.pickBefore()
                }
                MouseArea {
                    id: seam
                    readonly property bool level: st.doc.seamMode === "horizontal"
                    visible: st.doc.template === "compare" && st.doc.seamMode !== "side" && st.beforeTexture !== null
                    x: level ? tools.at.x : tools.at.x + tools.at.width * st.doc.seam - 30; y: level ? tools.at.y + tools.at.height * st.doc.seam - 30 : tools.at.y
                    width: level ? tools.at.width : 60; height: level ? 60 : tools.at.height
                    cursorShape: level ? Qt.SplitVCursor : Qt.SplitHCursor; preventStealing: true
                    onPositionChanged: function (e) { var p = mapToItem(tools, e.x, e.y); st.set("seam", Geometry.clamp(level ? (p.y - tools.at.y) / tools.at.height : (p.x - tools.at.x) / tools.at.width, 0.1, 0.9)) }
                }
            }
            // A breath of light when the picture leaves for the disk or clipboard.
            Rectangle { id: light; anchors.fill: parent; color: "white"; opacity: 0; visible: opacity > 0 }
            NumberAnimation { id: flash; target: light; property: "opacity"; from: 0.35; to: 0; duration: Commons.Style.duration(250); easing.type: Easing.OutCubic }
            NumberAnimation { id: swapIn; target: holder; property: "opacity"; from: 0.55; to: 1; duration: Commons.Style.duration(180); easing.type: Easing.OutCubic }
        }
    }

    PictureEditor {
        id: editor
        visible: st.view === "picture"
        st: st_; shot: st_.shot
        x: st.gap; width: parent.width - st.gap * 2; y: top.y + top.height + st.gap; height: parent.height - y - st.gap
        onFinished: { st.view = "page"; st.sink() }
    }
    SetupView {
        id: theirs
        visible: st.view === "setup"
        st: st_
        x: st.gap * 2; width: parent.width - st.gap * 4; y: top.y + top.height + st.gap; height: parent.height - y - st.gap * 2
        onClosed: { st.view = "page"; st.sink() }
        onSaid: function (t) { toast.say(t) }
    }

    // Where a new capture can come from
    MouseArea { anchors.fill: parent; visible: captures.visible; onPressed: captures.visible = false }
    Rectangle {
        id: captures
        visible: false
        anchors { right: parent.right; rightMargin: st.gap; top: parent.top; topMargin: top.y + top.height + 6 }
        width: Commons.Style.space(230); height: list.implicitHeight + 12
        color: Commons.Color.background; border.width: 1; border.color: Qt.alpha(Commons.Color.foreground, 0.2); radius: Commons.Style.cornerRadius
        Column {
            id: list
            x: 6; y: 6; width: parent.width - 12
            component Way: Press {
                id: way
                property string text
                property string note: ""
                quiet: true; width: parent.width; height: Commons.Style.space(30)
                Txt { anchors.verticalCenter: parent.verticalCenter; x: 10; text: way.text; width: parent.width - 20 }
                Txt { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 10; text: way.note; dim: true }
            }
            function go(mode, arg) { captures.visible = false; st.sink(); st.recapture(mode, arg) }
            Way { text: "This screen again"; note: "Ctrl R"; onPressed: list.go("monitor", "") }
            Repeater {
                model: Quickshell.screens.length > 1 ? Quickshell.screens : []
                Way { required property var modelData; text: modelData.name; note: modelData.width + " × " + modelData.height; onPressed: list.go("monitor", modelData.name) }
            }
            Way { visible: Quickshell.screens.length > 1; text: "All screens"; onPressed: list.go("all", "") }
            Way { text: "Part of the screen"; onPressed: list.go("region", "") }
            Rectangle { width: parent.width; height: 1; color: Qt.alpha(Commons.Color.foreground, 0.12) }
            Way { text: "Open a picture"; onPressed: { captures.visible = false; st.pickPicture() } }
            Way { text: "Paste a picture"; onPressed: list.go("clipboard", "") }
        }
    }

    FilePicker { id: picker; anchors.centerIn: parent; width: Math.min(parent.width - 60, Commons.Style.space(860)); height: Math.min(parent.height - 80, Commons.Style.space(600)); onClosed: st.sink() }
    Shortcuts { visible: st.help; onClosed: st.help = false }

    Rectangle {
        id: toast
        property string path: ""
        property bool bad: false
        function say(text, file) { words.text = text; path = file || ""; bad = false; hide.interval = file ? 7000 : 3000; up = true; hide.restart() }
        function fail(text) { words.text = text; path = ""; bad = true; hide.interval = 8000; up = true; hide.restart() }
        property bool up: false
        Timer { id: hide; onTriggered: toast.up = false }
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - st.gap * (up ? 2 : 1); opacity: up ? 1 : 0; visible: opacity > 0
        Behavior on y { NumberAnimation { duration: Commons.Style.duration(200); easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(150) } }
        width: said.implicitWidth + 28; height: Commons.Style.space(46)
        color: bad ? Commons.Color.background : Commons.Color.foreground; radius: Commons.Style.cornerRadius
        border.width: bad ? 2 : 0; border.color: Commons.Color.urgent
        Accessible.role: Accessible.AlertMessage; Accessible.name: words.text
        Row {
            id: said
            anchors.centerIn: parent; spacing: 14
            Txt { id: words; anchors.verticalCenter: parent.verticalCenter; color: toast.bad ? Commons.Color.foreground : Commons.Color.background; font.weight: Font.Bold; elide: Text.ElideRight; width: Math.min(implicitWidth, st.width - 220) }
            Rectangle {
                visible: toast.path !== ""; anchors.verticalCenter: parent.verticalCenter
                width: open.implicitWidth + 20; height: Commons.Style.space(28); radius: Commons.Style.cornerRadius; color: Qt.alpha(Commons.Color.background, over.containsMouse ? 0.3 : 0.16)
                Txt { id: open; anchors.centerIn: parent; text: "Open folder"; color: Commons.Color.background }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: st.reveal(toast.path) }
            }
        }
    }
    function say(text) { toast.say(text) }
    function fail(text) { toast.fail(text) }

    // The way in: the desktop itself shrinks into its frame.
    property bool shown: false
    Frame {
        id: flight
        visible: false
        source: shot.texture
        property real t: 0
        property rect dest: Qt.rect(0, 0, 100, 100)
        x: dest.x * t; y: dest.y * t
        width: st.width + (dest.width - st.width) * t; height: st.height + (dest.height - st.height) * t
        radius: scene.frameRadius * holder.k * t
        opacity: t < 0.7 ? 1 : 1 - (t - 0.7) / 0.3
    }
    function enter() {
        if (shown) return
        shown = true
        var whole = Math.abs(shot.shotWidth / shot.shotHeight - width / height) < 0.03
        if (Commons.Style.reduceMotion || !whole || !scene.shotItem) { fade.start(); return }
        var a = scene.shotItem.mapToItem(st, 0, 0), b = scene.shotItem.mapToItem(st, scene.shotItem.width, scene.shotItem.height)
        flight.dest = Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y)
        flight.visible = true
        fly.start()
    }
    SequentialAnimation {
        id: fly
        ParallelAnimation {
            NumberAnimation { target: flight; property: "t"; from: 0; to: 1; duration: Commons.Style.duration(250); easing.type: Easing.Bezier; easing.bezierCurve: [0.3, 0, 0.1, 1, 1, 1] }
            NumberAnimation { target: st; property: "shade"; from: 0; to: 1; duration: Commons.Style.duration(200) }
            SequentialAnimation { PauseAnimation { duration: Commons.Style.duration(150) } NumberAnimation { target: holder; property: "opacity"; from: 0; to: 1; duration: Commons.Style.duration(100) } }
        }
        ScriptAction { script: { flight.visible = false; strip.live = true } }
    }
    SequentialAnimation {
        id: fade
        ParallelAnimation {
            NumberAnimation { target: st; property: "shade"; from: 0; to: 1; duration: Commons.Style.duration(160) }
            NumberAnimation { target: holder; property: "opacity"; from: 0; to: 1; duration: Commons.Style.duration(160) }
        }
        ScriptAction { script: strip.live = true }
    }
}
