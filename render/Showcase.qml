import QtQuick
import "../models/Geometry.js" as Geometry
import "../models/Palette.js" as Palette

// The scene. The studio shows it scaled down, the exporter grabs it at the
// output size, so what you see is what you save. Templates read everything
// they need from here, as `s`.
Item {
    id: root

    property var doc
    property var palette
    property var rows: []
    property var plugins: []
    property var landmarks: []
    property var texture: null
    property real shotWidth: 16
    property real shotHeight: 9
    property var beforeTexture: null
    property real beforeWidth: 0
    property real beforeHeight: 0
    property url wallpaper: ""
    property string font: "monospace"
    property date taken: new Date()
    property string templateId: doc.template
    property string aspectId: doc.aspect

    readonly property real ratio: Geometry.ratio(aspectId, shotWidth, shotHeight, doc.custom)
    readonly property var sceneSize: templateId === "minimal" && aspectId === "original" ? minimalScene() : Geometry.scene(ratio)
    width: sceneSize.w
    height: sceneSize.h

    readonly property real margin: 36 + doc.pad * 88
    readonly property bool wide: width / height > 1.2
    readonly property bool tall: width / height < 0.72
    readonly property string fontFamily: doc.font || font

    // The colour text has to be readable on.
    readonly property string groundColor: {
        if ((doc.background === "color" || doc.background === "gradient") && doc.color) return Palette.hex(doc.color, Palette.page(palette))
        if (doc.background === "wallpaper" || doc.background === "image") return Palette.mix(Palette.page(palette), "#000000", Palette.isDark(palette.background) ? 0.25 : 0)
        if (templateId === "magazine" && doc.background === "auto") return Palette.mix(palette.foreground, palette.background, Palette.isDark(palette.background) ? 0.04 : 0.0)
        if (templateId === "cinema" && doc.background === "auto") return "#08090b"
        if ((templateId === "terminal" || templateId === "blueprint") && doc.background === "auto") return palette.background
        return Palette.page(palette)
    }
    readonly property var roles: {
        var r = Palette.roles(palette, groundColor)
        if (doc.ink) { r.ink = Palette.hex(doc.ink, r.ink); r.soft = Palette.mix(r.ink, groundColor, 0.3) }
        return r
    }
    readonly property var swatches: Palette.swatches(palette)
    readonly property real frameRadius: doc.radius * 40
    readonly property real borderWidth: Math.round(doc.border * 14)
    readonly property color borderColor: Palette.hex(doc.borderColor, palette.accent)
    readonly property var shown: doc.showMeta ? rows : []
    readonly property var featured: plugins
    // Marks live on the whole capture. The ones a crop cut away are left out.
    readonly property var marks: {
        var out = []
        ;(doc.marks || landmarks).forEach(function (m) { var p = Geometry.inCrop(m, doc.crop); if (p) out.push(Object.assign({}, m, p)) })
        return out
    }
    readonly property string themeName: value("theme") || "Omarchy"
    readonly property string title: doc.title || themeName
    readonly property bool transparent: doc.background === "none"

    // The rectangle the capture occupies, for tools laid over the preview.
    readonly property var shotItem: loader.item ? loader.item.shot : null
    readonly property bool ready: loader.status === Loader.Ready

    // The exported picture's size in pixels.
    readonly property var pixels: {
        var o = Geometry.output(aspectId, doc.size, shotWidth, shotHeight, doc.custom)
        return templateId === "minimal" && aspectId === "original" ? { w: o.w, h: Math.round(o.w * height / width / 2) * 2 } : o
    }

    function value(id) {
        for (var i = 0; i < rows.length; i++) if (rows[i].id === id) return rows[i].value
        return ""
    }
    function without(ids) { return shown.filter(function (r) { return ids.indexOf(r.id) < 0 }) }
    function contain(w, h, bw, bh) { return Geometry.contain(w, h, bw, bh) }
    function cover(w, h, bw, bh, ax, ay) { return Geometry.cover(w, h, bw, bh, ax, ay) }
    function spread(t, h, a, b) { return Geometry.spread(t, h, a, b) }
    function mix(a, b, t) { return Palette.mix(a, b, t) }
    function readable(c, g, m) { return Palette.readable(c, g, m) }
    function near(a, b) { return Palette.vanishes(a, b) }
    function serial() { return Geometry.serial(themeName + swatches.join("")) }
    function dateText() { return Qt.formatDate(taken, "yyyy-MM-dd") }

    // Equal padding on every side needs a page shaped by the capture.
    function minimalScene() {
        var r = shotWidth / shotHeight
        var s = Geometry.scene(r)
        var m = margin * 0.9
        var w = s.w, h = (w - 2 * m) / r + 2 * m
        return { w: Math.round(w), h: Math.round(h) }
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.transparent
        color: root.roles.ground
    }
    Rectangle {
        anchors.fill: parent
        visible: root.doc.background === "gradient"
        gradient: Gradient {
            GradientStop { position: 0; color: root.roles.ground }
            GradientStop { position: 1; color: Palette.hex(root.doc.color2, Palette.mix(root.roles.ground, root.palette.accent, 0.38)) }
        }
    }
    Backdrop {
        anchors.fill: parent
        visible: root.doc.background === "wallpaper" || root.doc.background === "image"
        source: visible ? (root.doc.background === "image" ? root.doc.image : root.wallpaper) : ""
        blur: root.doc.background === "image" ? 0.15 : 1
        Rectangle { anchors.fill: parent; color: root.roles.ground; opacity: 0.58; visible: parent.ready }
    }
    Loader {
        id: loader
        anchors.fill: parent
    }
    function load() {
        var id = templateId
        loader.setSource(Qt.resolvedUrl("../templates/" + id.charAt(0).toUpperCase() + id.slice(1) + ".qml"), { s: root })
    }
    onTemplateIdChanged: load()
    Component.onCompleted: load()
}
