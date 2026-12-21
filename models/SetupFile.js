.pragma library
.import "Fields.js" as Fields
.import "Palette.js" as Palette
.import "Share.js" as Share

// The .ricekit.json setup file. Everything read from one is untrusted: parse()
// copies known keys into a new object, so nothing unexpected survives, and no
// value from a file is ever executed.

var FORMAT = "ricekit-setup"
var VERSION = 1
var MAX_BYTES = 65536
var MAX_PLUGINS = 60
var FIELD_IDS = ["theme", "wallpaper", "font", "bar", "wm", "terminal", "editor", "shell", "os", "browser", "files", "icons", "cursor", "gaps", "border", "rounding"]

function build(s) {
    var out = { format: FORMAT, version: VERSION, name: Fields.clean(s.title) || "My Omarchy setup" }
    if (s.note) out.description = Fields.clean(s.note, 280)
    if (s.author) out.author = Fields.clean(s.author, 60)
    out.setup = {}
    s.rows.forEach(function (r) { if (r.on && r.value && FIELD_IDS.indexOf(r.id) >= 0) out.setup[r.id] = r.value })
    var links = {}
    if (Share.httpUrl(s.themeUrl)) links.theme = Share.httpUrl(s.themeUrl)
    if (Share.httpUrl(s.wallpaperUrl)) links.wallpaper = Share.httpUrl(s.wallpaperUrl)
    if (Object.keys(links).length) out.links = links
    out.palette = { background: s.palette.background, foreground: s.palette.foreground, accent: s.palette.accent, colors: s.palette.colors.slice(0, 6) }
    out.plugins = s.plugins.map(function (p) {
        var q = { id: p.id, name: p.name }
        if (p.version) q.version = p.version
        if (p.url) q.repository = p.url
        return q
    })
    out.generator = "RiceKit " + s.version
    return out
}

function fail(message) { return { ok: false, error: message } }

function parse(text) {
    if (typeof text !== "string" || !text.trim()) return fail("The file is empty.")
    if (text.length > MAX_BYTES) return fail("The file is larger than 64 KB, so it is not a setup file.")
    var j
    try { j = JSON.parse(text) } catch (e) { return fail("The file is not valid JSON.") }
    if (!j || typeof j !== "object" || Array.isArray(j) || j.format !== FORMAT) return fail("This is not a RiceKit setup file.")
    if (typeof j.version !== "number" || j.version < 1 || j.version % 1) return fail("The setup file has no valid version.")
    if (j.version > VERSION) return fail("This setup file needs a newer RiceKit.")

    var s = { name: Fields.clean(j.name) || "Untitled setup", description: Fields.clean(j.description, 280), author: Fields.clean(j.author, 60), setup: {}, links: {}, plugins: [], palette: null, dropped: 0 }
    var setup = j.setup && typeof j.setup === "object" ? j.setup : {}
    FIELD_IDS.forEach(function (id) { if (typeof setup[id] === "string" && Fields.safe(setup[id])) s.setup[id] = Fields.safe(setup[id]) })
    var links = j.links && typeof j.links === "object" ? j.links : {}
    ;["theme", "wallpaper"].forEach(function (k) { if (Share.httpUrl(links[k])) s.links[k] = Share.httpUrl(links[k]) })

    var p = j.palette
    if (p && typeof p === "object" && Palette.isHex(p.background) && Palette.isHex(p.foreground)) {
        var hues = Array.isArray(p.colors) ? p.colors.filter(Palette.isHex).slice(0, 6) : []
        s.palette = { background: p.background, foreground: p.foreground, accent: Palette.hex(p.accent, p.foreground), colors: hues }
    }

    var seen = {}
    var list = Array.isArray(j.plugins) ? j.plugins : []
    list.slice(0, MAX_PLUGINS).forEach(function (q) {
        var id = q && typeof q === "object" ? Fields.pluginId(q.id) : ""
        if (!id || seen[id]) { s.dropped++; return }
        seen[id] = true
        s.plugins.push({ id: id, name: Fields.clean(q.name, 40) || id, version: Fields.clean(q.version, 20), url: Fields.publicUrl(q.repository) })
    })
    s.dropped += Math.max(0, list.length - MAX_PLUGINS)
    return { ok: true, setup: s }
}

function same(a, b) { return String(a).toLowerCase().replace(/[^a-z0-9]+/g, "") === String(b).toLowerCase().replace(/[^a-z0-9]+/g, "") }

// Versions differ between machines without the setup looking any different.
function name(v) { return String(v).replace(/\s+v?\d+(\.\d+)*$/, "") }

// status: "same", "different" or "unknown" for fields; "installed",
// "disabled" or "missing" for plugins.
function compare(theirs, rows, plugins) {
    var mine = {}, have = {}
    rows.forEach(function (r) { mine[r.id] = r.detected })
    plugins.forEach(function (p) { have[p.id] = p })
    return {
        fields: FIELD_IDS.filter(function (id) { return theirs.setup[id] }).map(function (id) {
            var label = Fields.SPEC.filter(function (s) { return s.id === id })[0].label
            var m = mine[id] || "", t = theirs.setup[id]
            return { id: id, label: label, theirs: t, mine: m, status: !m ? "unknown" : same(name(m), name(t)) ? "same" : "different" }
        }),
        plugins: theirs.plugins.map(function (p) {
            var h = have[p.id]
            return { id: p.id, name: p.name, url: p.url, status: !h ? "missing" : h.enabled ? "installed" : "disabled" }
        })
    }
}

// Commands are assembled here from an id and an allow-listed https URL, never
// taken from the file. They are only ever copied for the user to review.
function installText(result) {
    return result.plugins.filter(function (p) { return p.status === "missing" && p.url })
        .map(function (p) { return "omarchy plugin add " + p.url + ".git --enable" }).join("\n")
}

function marketplaceUrl(id) { return "https://plugins.omarchy.org/plugin.html?id=" + encodeURIComponent(id) }
