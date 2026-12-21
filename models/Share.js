.pragma library

// Text descriptions of a setup, in the dialects people paste them into.

var HOME = "https://github.com/atomosdovini/omarchy-ricekit"

var FORMATS = [
    { id: "markdown", label: "Markdown" }, { id: "reddit", label: "Reddit" }, { id: "discord", label: "Discord" },
    { id: "readme", label: "README" }, { id: "text", label: "Plain text" }, { id: "caption", label: "Caption" }
]

function esc(text) { return String(text).replace(/([\\`*_\[\]<>|~#])/g, "\\$1") }

function link(name, url) { return url ? "[" + esc(name) + "](" + url + ")" : esc(name) }

function httpUrl(url) {
    var v = String(url || "").trim()
    return v.length <= 300 && /^https:\/\/[A-Za-z0-9.-]+\.[A-Za-z]{2,}(\/[^\s<>"'`\\()]*)?$/.test(v) ? v : ""
}

// s: { title, author, note, rows, plugins, wallpaperUrl, themeUrl, credit }
function compose(format, s) {
    var rows = s.rows.filter(function (r) { return r.value })
    var plugins = s.plugins || []
    var wall = httpUrl(s.wallpaperUrl), theme = httpUrl(s.themeUrl)
    var title = s.title || "My Omarchy setup"
    var out = []

    function value(r, linked) {
        if (linked && r.id === "theme" && theme) return link(r.value, theme)
        if (linked && r.id === "wallpaper" && wall) return link(r.value, wall)
        return linked ? esc(r.value) : r.value
    }

    if (format === "caption") {
        var by = {}
        rows.forEach(function (r) { by[r.id] = r.value })
        var bits = [by.wm ? "Hyprland" : "", by.font, by.bar && by.bar !== "Omarchy bar" ? by.bar : ""].filter(Boolean)
        out.push((by.theme ? by.theme + " on Omarchy" : title) + (bits.length ? ". " + bits.join(", ") + "." : "."))
        if (s.credit) out.push("Made with RiceKit")
        return out.join("\n")
    }

    if (format === "text") {
        var width = rows.reduce(function (w, r) { return Math.max(w, r.label.length) }, 0)
        out.push(title)
        if (s.note) out.push(s.note)
        out.push("")
        rows.forEach(function (r) { out.push(r.label + new Array(width - r.label.length + 3).join(" ") + value(r, false)) })
        if (plugins.length) {
            out.push("", "Plugins")
            plugins.forEach(function (p) { out.push("  " + p.name + (p.url ? "  " + p.url : "")) })
        }
        if (wall) out.push("", "Wallpaper  " + wall)
        if (s.credit) out.push("", "Made with RiceKit  " + HOME)
        return out.join("\n")
    }

    if (format === "readme") {
        out.push("## " + esc(title), "")
        if (s.note) out.push(esc(s.note), "")
        out.push("| | |", "|---|---|")
        rows.forEach(function (r) { out.push("| **" + r.label + "** | " + value(r, true) + " |") })
        if (plugins.length) out.push("| **Plugins** | " + plugins.map(function (p) { return link(p.name, p.url) }).join(", ") + " |")
        if (wall && !rows.some(function (r) { return r.id === "wallpaper" })) out.push("| **Wallpaper** | " + link("Source", wall) + " |")
        if (s.credit) out.push("", "<sub>Made with [RiceKit](" + HOME + ")</sub>")
        return out.join("\n")
    }

    // Discord renders headings and lists, but unfurls every bare link.
    var quiet = format === "discord"
    function l(name, url) { return url ? "[" + esc(name) + "](" + (quiet ? "<" + url + ">" : url) + ")" : esc(name) }
    out.push((format === "reddit" ? "**" + esc(title) + "**" : "## " + esc(title)), "")
    if (s.note) out.push(esc(s.note), "")
    rows.forEach(function (r) {
        var v = r.id === "theme" && theme ? l(r.value, theme) : r.id === "wallpaper" && wall ? l(r.value, wall) : esc(r.value)
        out.push((format === "reddit" ? "* **" + r.label + ":** " : "- **" + r.label + ":** ") + v)
    })
    if (plugins.length) {
        out.push("", format === "reddit" ? "**Plugins**" : "### Plugins", "")
        plugins.forEach(function (p) { out.push((format === "reddit" ? "* " : "- ") + l(p.name, p.url)) })
    }
    if (wall && !rows.some(function (r) { return r.id === "wallpaper" })) out.push("", "Wallpaper: " + l("source", wall))
    if (s.credit) out.push("", "Made with " + l("RiceKit", HOME))
    return out.join("\n")
}
