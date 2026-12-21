.pragma library

// Colour math for the showcase. Colours are "#rrggbb" strings throughout, so
// this file runs the same in QML and in the Node tests.

var FALLBACK = {
    background: "#16181d", foreground: "#d6d9e0", accent: "#8fb0d9",
    colors: ["#d98a8a", "#dcc08a", "#9fc08f", "#8cc0bd", "#8fb0d9", "#b79bd0"]
}

function isHex(value) {
    return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
}

function hex(value, fallback) {
    if (typeof value === "string") {
        var v = value.trim()
        if (/^[0-9a-fA-F]{3}$|^[0-9a-fA-F]{6}$/.test(v)) v = "#" + v
        if (/^#[0-9a-fA-F]{3}$/.test(v)) v = "#" + v[1] + v[1] + v[2] + v[2] + v[3] + v[3]
        if (isHex(v)) return v.toLowerCase()
    }
    return fallback
}

function rgb(color) {
    color = String(color)
    return [1, 3, 5].map(function (i) { return parseInt(color.substr(i, 2), 16) })
}

function toHex(channels) {
    return "#" + channels.map(function (c) {
        var n = Math.max(0, Math.min(255, Math.round(c)))
        return (n < 16 ? "0" : "") + n.toString(16)
    }).join("")
}

function mix(a, b, t) {
    var x = rgb(a), y = rgb(b)
    return toHex([0, 1, 2].map(function (i) { return x[i] + (y[i] - x[i]) * t }))
}

function luminance(color) {
    var c = rgb(color).map(function (v) {
        v /= 255
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    })
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
}

function contrast(a, b) {
    var x = luminance(a), y = luminance(b)
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}

function isDark(color) { return luminance(color) < 0.18 }

// The wanted colour, pushed towards black or white only as far as it takes to
// be readable on `ground`. Keeps a theme's hue where a hard swap would not.
function readable(color, ground, minimum) {
    var pole = contrast("#ffffff", ground) >= contrast("#000000", ground) ? "#ffffff" : "#000000"
    for (var t = 0; t <= 1.0001; t += 0.05) {
        var candidate = mix(color, pole, Math.min(1, t))
        if (contrast(candidate, ground) >= minimum) return candidate
    }
    return pole
}

// Whether a swatch would vanish on a ground: close in light and in hue.
function vanishes(a, b) {
    var x = rgb(a), y = rgb(b)
    var apart = Math.sqrt([0, 1, 2].reduce(function (s, i) { return s + Math.pow(x[i] - y[i], 2) }, 0))
    return contrast(a, b) < 1.25 && apart < 60
}

// Parses an Omarchy colors.toml. Unknown lines are ignored; whatever is
// missing or malformed comes from the fallback.
function parse(toml) {
    var raw = {}
    String(toml || "").slice(0, 20000).split("\n").forEach(function (line) {
        var m = line.match(/^\s*([A-Za-z0-9_]+)\s*=\s*["']([^"']*)["']/)
        if (m) raw[m[1]] = hex(m[2], null)
    })
    var background = raw.background || FALLBACK.background
    var foreground = raw.foreground || (raw.background ? readable(FALLBACK.foreground, background, 7) : FALLBACK.foreground)
    // Red round to magenta, as a rainbow runs. Omarchy's own themes name their
    // colours; older and converted ones number them the ANSI way.
    var hues = [["red", 1], ["yellow", 3], ["green", 2], ["cyan", 6], ["blue", 4], ["magenta", 5]].map(function (n, i) {
        return raw[n[0]] || raw["color" + n[1]] || FALLBACK.colors[i]
    })
    return {
        background: background,
        foreground: foreground,
        accent: raw.accent || raw.blue || raw.color4 || FALLBACK.accent,
        colors: hues,
        complete: !!(raw.background && raw.foreground)
    }
}

// Eight swatches that describe the theme: ground, six hues, ink.
function swatches(palette) {
    return [palette.background].concat(palette.colors, [palette.foreground])
}

// Everything a template needs to draw on `ground`.
function roles(palette, ground) {
    var ink = readable(palette.foreground, ground, 7)
    return {
        ground: ground,
        ink: ink,
        soft: readable(mix(ink, ground, 0.38), ground, 4.5),
        faint: mix(ink, ground, 0.72),
        line: mix(ink, ground, 0.84),
        surface: mix(ground, ink, isDark(ground) ? 0.06 : 0.05),
        accent: readable(palette.accent, ground, 3),
        dark: isDark(ground)
    }
}

// The page a template sits on when the background is automatic: the theme's
// own ground moved a step, so the desktop never melts into it.
function page(palette) {
    return isDark(palette.background) ? mix(palette.background, "#000000", 0.32)
                                      : mix(palette.background, palette.foreground, 0.09)
}
