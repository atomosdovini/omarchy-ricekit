.pragma library

// Shapes, sizes and file names. Pure functions, shared with the tests.

var ASPECTS = [
    { id: "16:9", w: 16, h: 9 }, { id: "1:1", w: 1, h: 1 }, { id: "4:5", w: 4, h: 5 },
    { id: "9:16", w: 9, h: 16 }, { id: "original", w: 0, h: 0 }, { id: "16:10", w: 16, h: 10 },
    { id: "4:3", w: 4, h: 3 }, { id: "21:9", w: 21, h: 9 }, { id: "card", w: 5, h: 7 }, { id: "custom", w: 0, h: 0 }
]

// Long edge of the export, in pixels.
var SIZES = [
    { id: "1080", label: "1080p", edge: 1920 },
    { id: "1440", label: "1440p", edge: 2560 },
    { id: "4k", label: "4K", edge: 3840 }
]

var MAX_EDGE = 8192
var MAX_PIXELS = 40e6
var SCENE_AREA = 1600 * 900

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

// The ratio of an aspect id. "original" follows the screenshot.
function ratio(id, shotW, shotH, custom) {
    if (id === "custom") {
        var c = customSize(custom)
        return c ? c.w / c.h : 16 / 9
    }
    for (var i = 0; i < ASPECTS.length; i++)
        if (ASPECTS[i].id === id && ASPECTS[i].h) return ASPECTS[i].w / ASPECTS[i].h
    return shotW > 0 && shotH > 0 ? clamp(shotW / shotH, 0.4, 3.6) : 16 / 9
}

function customSize(text) {
    var m = String(text || "").match(/^\s*(\d{2,5})\s*[x×:, ]\s*(\d{2,5})\s*$/i)
    if (!m) return null
    var w = +m[1], h = +m[2]
    if (w < 64 || h < 64 || w > MAX_EDGE || h > MAX_EDGE || w * h > MAX_PIXELS) return null
    if (w / h > 4 || w / h < 0.25) return null
    return { w: w, h: h }
}

// Templates draw in a scene of constant area, so type and spacing keep the
// same visual weight whatever the shape.
// A point on the whole capture, as a point on the cropped one. Null when it is
// outside. Without a crop nothing changes.
function inCrop(point, crop) {
    if (!crop) return { x: point.x, y: point.y }
    var x = (point.x - crop.x) / crop.w, y = (point.y - crop.y) / crop.h
    return x < 0 || x > 1 || y < 0 || y > 1 ? null : { x: x, y: y }
}
function outOfCrop(point, crop) { return crop ? { x: crop.x + point.x * crop.w, y: crop.y + point.y * crop.h } : point }

function scene(r) {
    var h = Math.sqrt(SCENE_AREA / r)
    return { w: Math.round(h * r), h: Math.round(h) }
}

function output(aspect, size, shotW, shotH, custom) {
    if (aspect === "custom") {
        var c = customSize(custom)
        if (c) return c
    }
    var edge = 1920
    SIZES.forEach(function (s) { if (s.id === size) edge = s.edge })
    var r = ratio(aspect, shotW, shotH, custom)
    // Social shapes are named by their short edge: 1080 × 1350, 1080 × 1920.
    var w, h
    if (aspect === "1:1" || aspect === "4:5" || aspect === "card") { w = edge * 9 / 16; h = w / r }
    else if (r >= 1) { w = edge; h = edge / r }
    else { h = edge; w = edge * r }
    // Even dimensions keep video tools happy.
    return { w: Math.round(w / 2) * 2, h: Math.round(h / 2) * 2 }
}

function contain(w, h, boxW, boxH) {
    if (!(w > 0 && h > 0)) return { w: boxW, h: boxH }
    var s = Math.min(boxW / w, boxH / h)
    return { w: w * s, h: h * s }
}

// Normalised source rectangle that covers a box without stretching.
// ax and ay (0 to 1) choose which part survives.
function cover(w, h, boxW, boxH, ax, ay) {
    if (!(w > 0 && h > 0 && boxW > 0 && boxH > 0)) return { x: 0, y: 0, w: 1, h: 1 }
    var s = Math.max(boxW / w, boxH / h)
    var cw = Math.min(1, boxW / (w * s)), ch = Math.min(1, boxH / (h * s))
    return { x: (1 - cw) * ax, y: (1 - ch) * ay, w: cw, h: ch }
}

// A rectangle dragged in any direction, clipped to the unit square.
function unitRect(x0, y0, x1, y1) {
    var l = clamp(Math.min(x0, x1), 0, 1), r = clamp(Math.max(x0, x1), 0, 1)
    var t = clamp(Math.min(y0, y1), 0, 1), b = clamp(Math.max(y0, y1), 0, 1)
    return { x: l, y: t, w: r - l, h: b - t }
}

// Labels in a column, each as close to its target as the others allow.
function spread(targets, height, top, bottom) {
    var order = targets.map(function (y, i) { return { y: y, i: i } }).sort(function (a, b) { return a.y - b.y || a.i - b.i })
    var n = order.length, out = [], cursor = top
    order.forEach(function (o, k) {
        var latest = bottom - (n - k) * height
        o.p = Math.max(cursor, Math.min(o.y - height / 2, latest))
        cursor = o.p + height
    })
    order.forEach(function (o) { out[o.i] = o.p })
    return out
}

function slug(text) {
    var s = String(text || "").normalize("NFKD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
        .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 48).replace(/-+$/, "")
    return s || "setup"
}

function pad(n) { return (n < 10 ? "0" : "") + n }

function stamp(d) {
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
        + "-" + pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds())
}

function fileName(theme, date, extension) {
    return "ricekit-" + slug(theme) + "-" + stamp(date) + "." + extension
}

// A short, stable serial for a setup card: same theme and colours, same number.
function serial(text) {
    var h = 2166136261
    for (var i = 0; i < text.length; i++) { h ^= text.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0 }
    return ("000000" + h.toString(16).toUpperCase()).slice(-6)
}
