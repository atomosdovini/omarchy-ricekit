.pragma library

// The editable document: what the user has chosen. Plain JSON, so undo is a
// list of snapshots and presets are a subset of keys.

var TEMPLATES = [
    { id: "studio", name: "Studio", note: "Product shot with a caption", aspect: "16:9" },
    { id: "blueprint", name: "Blueprint", note: "Measured, numbered, annotated", aspect: "16:9" },
    { id: "bento", name: "Bento", note: "Desktop, colors, type, plugins", aspect: "16:9" },
    { id: "terminal", name: "Terminal", note: "A fetch, with a picture", aspect: "16:9" },
    { id: "magazine", name: "Magazine", note: "Big type, inverted page", aspect: "4:5" },
    { id: "cinema", name: "Cinema", note: "Afloat over your wallpaper", aspect: "16:9" },
    { id: "card", name: "Setup Card", note: "One collectible per setup", aspect: "card" },
    { id: "minimal", name: "Minimal", note: "Just the desktop", aspect: "original" },
    { id: "compare", name: "Before & After", note: "Two captures, one seam", aspect: "16:9" }
]

var STYLE_KEYS = ["template", "aspect", "custom", "size", "format", "background", "color", "color2", "pad", "radius", "shadow", "soft",
    "border", "borderColor", "shotScale", "alignX", "alignY", "font", "textScale", "ink", "showPalette", "showMeta", "credit", "seamMode", "tilt"]
var REMEMBER_KEYS = STYLE_KEYS.concat(["author", "folder", "fields", "plugins", "textFormat", "order"])

// The pictures are part of the document, next to their covers: undo can never
// bring one back without the other. `live` is the capture detection describes.
function defaults() {
    return {
        capture: "", before: "", live: "",
        template: "studio", aspect: "16:9", custom: "", size: "1440", format: "png",
        background: "auto", color: "", color2: "", image: "",
        pad: 0.5, radius: 0.35, shadow: 0.55, soft: 0.5, border: 0, borderColor: "", shotScale: 1, alignX: 0.5, alignY: 0.5,
        font: "", textScale: 1, ink: "",
        title: "", subtitle: "", note: "", author: "",
        themeUrl: "", wallpaperUrl: "",
        showPalette: true, showMeta: true, credit: true,
        fields: {}, plugins: {}, marks: null,
        redactions: [], beforeRedactions: [], crop: null, order: [],
        seam: 0.5, seamMode: "slant", labelA: "Before", labelB: "After", tilt: 0.5,
        folder: "", textFormat: "reddit"
    }
}

var CHOICES = {
    template: TEMPLATES.map(function (t) { return t.id }),
    aspect: ["16:9", "1:1", "4:5", "9:16", "original", "16:10", "4:3", "21:9", "card", "custom"],
    size: ["1080", "1440", "4k"], format: ["png", "jpg", "webp"],
    background: ["auto", "wallpaper", "gradient", "color", "image", "none"],
    seamMode: ["slant", "vertical", "horizontal", "side"],
    textFormat: ["markdown", "reddit", "discord", "readme", "text", "caption"]
}
var UNIT = ["pad", "radius", "shadow", "soft", "border", "alignX", "alignY", "tilt", "seam"]

function known(id) { return CHOICES.template.indexOf(id) >= 0 }
function template(id) {
    for (var i = 0; i < TEMPLATES.length; i++) if (TEMPLATES[i].id === id) return TEMPLATES[i]
    return TEMPLATES[0]
}

function clone(o) { return JSON.parse(JSON.stringify(o)) }

function pick(doc, keys) {
    var out = {}
    keys.forEach(function (k) { if (doc[k] !== undefined) out[k] = clone(doc[k]) })
    return out
}

// Lays saved values over the defaults, dropping anything of the wrong type or
// outside its range: a hand-edited settings file must not break the studio.
function restore(saved, keys) {
    var d = defaults()
    if (!saved || typeof saved !== "object") return d
    ;(keys || REMEMBER_KEYS).forEach(function (k) {
        var v = saved[k]
        if (v === undefined || v === null || typeof v !== typeof d[k] || Array.isArray(v) !== Array.isArray(d[k])) return
        if (k === "order") v = v.filter(function (x) { return typeof x === "string" }).slice(0, 40)
        if (CHOICES[k] && CHOICES[k].indexOf(v) < 0) return
        if (UNIT.indexOf(k) >= 0) v = Math.max(0, Math.min(1, +v || 0))
        if (k === "shotScale" || k === "textScale") v = Math.max(0.6, Math.min(1.4, +v || 1))
        if (typeof v === "string") v = v.slice(0, 300)
        d[k] = clone(v)
    })
    // These need a file or a colour chosen this session.
    if (d.background === "image" || (d.background === "color" && !d.color)) d.background = "auto"
    if (d.template === "compare") d.template = "studio"
    return d
}
