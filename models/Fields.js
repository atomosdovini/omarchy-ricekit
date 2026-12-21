.pragma library

// Turns the detector's raw report into the fields RiceKit shows, and applies
// the user's edits on top. Nothing outside this list ever reaches a template,
// the text exports or a setup file.

var MAX = 80

var SPEC = [
    { id: "theme", label: "Theme", on: true },
    { id: "wallpaper", label: "Wallpaper", on: false },
    { id: "font", label: "Font", on: true },
    { id: "bar", label: "Bar", on: true },
    { id: "wm", label: "WM", on: true },
    { id: "terminal", label: "Terminal", on: true },
    { id: "editor", label: "Editor", on: true },
    { id: "shell", label: "Shell", on: true },
    { id: "os", label: "OS", on: true },
    { id: "browser", label: "Browser", on: false },
    { id: "files", label: "Files", on: false },
    { id: "icons", label: "Icons", on: false },
    { id: "cursor", label: "Cursor", on: false },
    { id: "gaps", label: "Gaps", on: false },
    { id: "border", label: "Border", on: false },
    { id: "rounding", label: "Rounding", on: false },
    { id: "display", label: "Display", on: false },
    { id: "cpu", label: "CPU", on: false, hardware: true },
    { id: "gpu", label: "GPU", on: false, hardware: true },
    { id: "memory", label: "Memory", on: false, hardware: true },
    { id: "kernel", label: "Kernel", on: false, hardware: true }
]

var NAMES = {
    alacritty: "Alacritty", ghostty: "Ghostty", "com.mitchellh.ghostty": "Ghostty", kitty: "kitty", foot: "foot", wezterm: "WezTerm",
    nvim: "Neovim", neovim: "Neovim", vim: "Vim", helix: "Helix", hx: "Helix", code: "VS Code", vscode: "VS Code",
    cursor: "Cursor", zed: "Zed", zeditor: "Zed", emacs: "Emacs", sublime_text: "Sublime Text",
    chrome: "Chrome", "google-chrome": "Chrome", chromium: "Chromium", firefox: "Firefox", zen: "Zen", brave: "Brave", "brave-browser": "Brave",
    edge: "Edge", bash: "Bash", zsh: "Zsh", fish: "fish", nu: "Nushell",
    nautilus: "Files", "org.gnome.nautilus": "Files", thunar: "Thunar", dolphin: "Dolphin", folio: "Folio", yazi: "Yazi", obsidian: "Obsidian",
    spotify: "Spotify", discord: "Discord", signal: "Signal", steam: "Steam", mpv: "mpv", btop: "btop"
}

// One line of plain text: no control characters, no markup, bounded.
function clean(value, max) {
    if (value === undefined || value === null) return ""
    return String(value).replace(/[\u0000-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, " ")
        .replace(/\s+/g, " ").trim().slice(0, max || MAX)
}

// A detected value that looks like a path, an address or a login is dropped:
// better a missing row than a leak.
function safe(value) {
    var v = clean(value)
    if (/^(~|\/|file:)|\/home\/|\/run\/media\//.test(v)) return ""
    if (/\S+@\S+/.test(v)) return ""
    if (/\b\d{1,3}(\.\d{1,3}){3}\b/.test(v)) return ""
    if (/\b([0-9a-f]{2}:){5}[0-9a-f]{2}\b/i.test(v)) return ""
    return v
}

function appName(id) {
    var v = safe(id).replace(/\.desktop$/, "")
    if (!v) return ""
    var key = v.toLowerCase()
    if (key === "plain") return "" // Omarchy's word for "no editor chosen"
    if (NAMES[key]) return NAMES[key]
    if (/^(chrome|brave|chromium|msedge)-/.test(key)) return "Web app"
    if (key.indexOf(".") > 0) key = v = v.split(".").pop()
    if (NAMES[key.toLowerCase()]) return NAMES[key.toLowerCase()]
    return v.charAt(0).toUpperCase() + v.slice(1)
}

function fontName(name) {
    return safe(name).replace(/\s*Nerd Font( Mono| Propo)?$/i, "").replace(/([a-z])(Mono|Code|Sans)$/, "$1 $2").replace(/^JetBrainsMono$/i, "JetBrains Mono")
}

function titleCase(text) {
    return safe(text).replace(/[-_]+/g, " ").replace(/(^|\s)(\S)/g, function (m, a, b) { return a + b.toUpperCase() })
}

function wallpaperName(file) {
    var base = String(file || "").split("/").pop().replace(/\.[^.]+$/, "")
    var name = titleCase(base.replace(/^\d+[-_ ]+/, ""))
    // Themes number their wallpapers. "4" on its own says nothing.
    return /^\d+$/.test(name) ? "No. " + name : name
}

function px(v) { return v === undefined || v === null || v === "" || isNaN(+v) ? "" : +v + " px" }

function detected(raw) {
    raw = raw && typeof raw === "object" ? raw : {}
    var version = safe(raw.omarchyVersion).replace(/-\d+$/, "")
    var d = {
        theme: titleCase(raw.theme),
        wallpaper: wallpaperName(raw.wallpaper),
        font: fontName(raw.font),
        bar: raw.barName ? safe(raw.barName) : "",
        wm: raw.wm ? clean("Hyprland " + safe(raw.wm).replace(/^v/, "")) : "",
        terminal: appName(raw.terminal),
        editor: appName(raw.editor),
        shell: appName(String(raw.shell || "").split("/").pop()),
        os: version ? "Omarchy " + version : "Omarchy",
        browser: appName(raw.browser),
        files: appName(raw.files),
        icons: safe(raw.icons),
        cursor: safe(raw.cursor) === "default" ? "" : safe(raw.cursor),
        gaps: raw.gapsIn !== undefined && raw.gapsIn !== null && raw.gapsIn !== "" ? +raw.gapsIn + " / " + +raw.gapsOut + " px" : "",
        border: px(raw.border),
        rounding: px(raw.rounding),
        display: raw.width ? raw.width + " × " + raw.height + (raw.hz ? " · " + Math.round(raw.hz) + " Hz" : "") : "",
        cpu: safe(raw.cpu).replace(/\((R|TM)\)/gi, "").replace(/\s+(CPU|Processor)\b.*$/i, "").replace(/\s+w\/.*$/, "").replace(/\s+\d+-Core$/i, "").trim(),
        gpu: safe(raw.gpu),
        memory: raw.memoryKb ? Math.round(raw.memoryKb / 1048576) + " GB" : "",
        kernel: safe(raw.kernel).split("-")[0]
    }
    return d
}

// Rows for the inspector and the templates. `edits` is { id: { v, on } }.
function rows(found, edits, order) {
    edits = edits || {}
    order = Array.isArray(order) ? order : []
    function rank(id, i) { var at = order.indexOf(id); return at < 0 ? 100 + i : at }
    return SPEC.map(function (s) {
        var e = edits[s.id] || {}
        var has = typeof e.v === "string"
        var value = has ? clean(e.v) : (found[s.id] || "")
        return {
            id: s.id, label: s.label, value: value, detected: found[s.id] || "",
            source: has ? "you" : (found[s.id] ? "detected" : "missing"),
            on: e.on !== undefined ? !!e.on : s.on, hardware: !!s.hardware
        }
    }).map(function (r, i) { return { r: r, k: rank(r.id, i) } }).sort(function (a, b) { return a.k - b.k }).map(function (o) { return o.r })
}

function shown(all) { return all.filter(function (r) { return r.on && r.value !== "" }) }

function publicUrl(url) {
    var v = String(url || "").trim().replace(/\.git$/, "").replace(/\/+$/, "")
    return /^https:\/\/(github\.com|gitlab\.com|codeberg\.org|git\.sr\.ht)\/~?[A-Za-z0-9_.-]{1,64}\/[A-Za-z0-9_.-]{1,100}$/.test(v) ? v : ""
}

var TERMINALS = ["Alacritty", "Ghostty", "kitty", "foot", "WezTerm"]

function pluginId(id) {
    return typeof id === "string" && id.length <= 128 && /^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(id) && id.indexOf("..") < 0 ? id : ""
}

var LOOKS = /appearance|theme|wallpaper|\bbar\b|dock|desktop widget|widget cards|lock ?screen|visual|animation|cursor|font/i

// Third-party plugins. A link comes from the plugin's own manifest or from a
// check the user asked for (`checked`), never straight from a git remote.
function plugins(raw, picks, checked) {
    picks = picks || {}; checked = checked || {}
    var list = raw && Array.isArray(raw.plugins) ? raw.plugins : []
    return list.slice(0, 200).filter(function (p) { return p && pluginId(p.id) && !/^omarchy\./.test(p.id) }).map(function (p) {
        var origin = publicUrl(p.origin)
        return {
            id: p.id, name: clean(p.name, 40) || p.id, version: clean(p.version, 20), author: clean(p.author, 40),
            enabled: !!p.enabled,
            url: publicUrl(p.repository) || (origin && checked[origin] ? origin : ""),
            origin: origin,
            visual: LOOKS.test([p.category, p.description, (p.kinds || []).join(" ")].join(" ")),
            on: picks[p.id] !== undefined ? !!picks[p.id] : !!p.enabled && p.id !== "io.github.atomosdovini.ricekit"
        }
    }).sort(function (a, b) {
        return (b.enabled - a.enabled) || (b.visual - a.visual) || a.name.localeCompare(b.name)
    })
}

// What the compositor says is on this screen, in 0 to 1 coordinates.
function landmarks(raw, rowsById) {
    var m = raw && raw.monitor
    if (!m || !(m.w > 0 && m.h > 0)) return []
    var out = []
    function add(kind, label, value, r, ax, ay) {
        var x = (r.x - m.x + r.w * ax) / m.w, y = (r.y - m.y + r.h * ay) / m.h
        if (x < 0 || x > 1 || y < 0 || y > 1) return
        out.push({ kind: kind, label: label, value: value, x: x, y: y })
    }
    ;(raw.layers || []).forEach(function (l) {
        if (l.namespace !== "omarchy-bar" || !(l.w > 0 && l.h > 0)) return
        add("bar", "Bar", (rowsById.bar || "Omarchy bar"), l, l.w > l.h ? 0.3 : 0.5, l.w > l.h ? 0.5 : 0.3)
    })
    var seen = {}
    ;(raw.windows || []).filter(function (w) { return w.w > 40 && w.h > 40 })
        .sort(function (a, b) { return b.w * b.h - a.w * a.h })
        .forEach(function (w) {
            var name = appName(w.class)
            if (!name || seen[name] || out.length >= 4) return
            seen[name] = true
            var kind = name === rowsById.terminal || TERMINALS.indexOf(name) >= 0 ? "Terminal" : name === rowsById.browser ? "Browser" : name === rowsById.editor ? "Editor" : "Window"
            add("window", kind, name, w, 0.5, 0.42)
        })
    return out
}
