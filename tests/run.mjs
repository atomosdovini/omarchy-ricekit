// Runs the QML JavaScript models under Node. Usage: node --test tests/run.mjs
import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

const root = new URL("../", import.meta.url)
const cache = {}
function load(name) {
  if (cache[name]) return cache[name]
  const imports = {}
  const source = readFileSync(new URL(`models/${name}.js`, root), "utf8")
    .replace(/^\.pragma library.*$/m, "")
    .replace(/^\.import "(\w+)\.js" as (\w+)$/gm, (_, file, as) => { imports[as] = load(file); return "" })
  const context = vm.createContext({ ...imports, console, Math, JSON })
  vm.runInContext(source, context, { filename: name })
  return (cache[name] = context)
}
const plain = v => JSON.parse(JSON.stringify(v))
const [Palette, Geometry, Fields, Share, SetupFile, Doc] = ["Palette", "Geometry", "Fields", "Share", "SetupFile", "Doc"].map(load)
const report = JSON.parse(readFileSync(new URL("fixtures/report.json", import.meta.url), "utf8"))

test("palette: reads named and numbered colours, survives nonsense", () => {
  const named = Palette.parse('background = "#1a1b26"\nforeground="#a9b1d6"\naccent = "#7aa2f7"\nred = "#f7768e"\n')
  assert.equal(named.background, "#1a1b26")
  assert.equal(named.colors[0], "#f7768e")
  const ansi = Palette.parse('background = "#000"\nforeground = "#ffffff"\ncolor1 = "#ff0000"\ncolor4 = "#0000ff"')
  assert.equal(ansi.background, "#000000")
  assert.equal(ansi.colors[0], "#ff0000")
  assert.equal(ansi.accent, "#0000ff")
  for (const bad of ["", null, 'background = "url(evil)"', "\u0000".repeat(50), 'background = "#zzzzzz"']) {
    const p = Palette.parse(bad)
    assert.equal(p.colors.length, 6)
    for (const c of Palette.swatches(p)) assert.match(c, /^#[0-9a-f]{6}$/)
  }
})

test("palette: text is readable on every ground", () => {
  for (const bg of ["#000000", "#ffffff", "#1a1b26", "#eff1f5", "#808080", "#d4be98", "#ff0000", "#777777"]) {
    const r = Palette.roles({ background: bg, foreground: bg, accent: bg, colors: [] }, bg)
    const best = Math.max(Palette.contrast("#ffffff", bg), Palette.contrast("#000000", bg))
    assert.ok(Palette.contrast(r.ink, bg) >= Math.min(7, best) - 0.01, `ink on ${bg}`)
    assert.ok(Palette.contrast(r.soft, bg) >= 4.4, `soft on ${bg}`)
    assert.ok(Palette.contrast(r.accent, bg) >= 3, `accent on ${bg}`)
  }
})

test("geometry: output sizes and ratios", () => {
  const size = (...a) => plain(Geometry.output(...a))
  assert.deepEqual(size("16:9", "4k", 1, 1), { w: 3840, h: 2160 })
  assert.deepEqual(size("16:9", "1080", 1, 1), { w: 1920, h: 1080 })
  assert.deepEqual(size("1:1", "1080", 1, 1), { w: 1080, h: 1080 })
  assert.deepEqual(size("4:5", "1080", 1, 1), { w: 1080, h: 1350 })
  assert.deepEqual(size("9:16", "1080", 1, 1), { w: 1080, h: 1920 })
  assert.deepEqual(size("original", "1080", 2560, 1080), { w: 1920, h: 810 })
  assert.deepEqual(size("custom", "1080", 1, 1, "1280x720"), { w: 1280, h: 720 })
  for (const a of Geometry.ASPECTS) for (const s of Geometry.SIZES) {
    const o = Geometry.output(a.id, s.id, 1920, 1080, "")
    const scene = Geometry.scene(Geometry.ratio(a.id, 1920, 1080, ""))
    assert.ok(o.w * o.h <= Geometry.MAX_PIXELS)
    assert.ok(o.w % 2 === 0 && o.h % 2 === 0)
    assert.ok(Math.abs(o.w / o.h - scene.w / scene.h) < 0.006, `${a.id} ${s.id} would stretch`)
  }
})

test("geometry: custom sizes are bounded", () => {
  assert.deepEqual(plain(Geometry.customSize(" 1500 × 500 ")), { w: 1500, h: 500 })
  for (const bad of ["", "abc", "10x10", "99999x100", "8192x8192", "5000x200", "-5x100", "1e3x1e3"]) assert.equal(Geometry.customSize(bad), null, bad)
})

test("geometry: fitting never stretches", () => {
  for (const [w, h] of [[1920, 1080], [1080, 1920], [3440, 1440], [500, 500]]) for (const [bw, bh] of [[800, 600], [300, 900]]) {
    const f = Geometry.contain(w, h, bw, bh)
    assert.ok(f.w <= bw + 1e-6 && f.h <= bh + 1e-6 && Math.abs(f.w / f.h - w / h) < 1e-6)
    const c = Geometry.cover(w, h, bw, bh, 0.5, 0)
    assert.ok(Math.abs((c.w * w) / (c.h * h) - bw / bh) < 1e-6)
    assert.ok(c.x >= 0 && c.y >= 0 && c.x + c.w <= 1 + 1e-9 && c.y + c.h <= 1 + 1e-9)
  }
  assert.deepEqual(plain(Geometry.cover(0, 0, 0, 0, 0, 0)), { x: 0, y: 0, w: 1, h: 1 })
})

test("geometry: labels never overlap or leave their column", () => {
  for (const targets of [[10, 12, 14], [500, 1, 2, 499], [300], []]) {
    const y = plain(Geometry.spread(targets, 60, 0, 500)).sort((a, b) => a - b)
    y.forEach((v, i) => { assert.ok(v >= 0 && v + 60 <= 500.001); if (i) assert.ok(v - y[i - 1] >= 59.999) })
  }
})

test("geometry: redaction rectangles are clipped", () => {
  assert.deepEqual(plain(Geometry.unitRect(0.8, 0.9, -1, 0.5)), { x: 0, y: 0.5, w: 0.8, h: 0.4 })
})

test("geometry: file names are safe", () => {
  const d = new Date(2026, 11, 20, 14, 30, 52)
  assert.equal(Geometry.fileName("Tokyo Night", d, "png"), "ricekit-tokyo-night-2026-12-20-143052.png")
  assert.equal(Geometry.fileName("../../etc/passwd", d, "png"), "ricekit-etc-passwd-2026-12-20-143052.png")
  assert.equal(Geometry.fileName("Café ☕ `rm`", d, "png"), "ricekit-cafe-rm-2026-12-20-143052.png")
  assert.match(Geometry.fileName("日本", d, "png"), /^ricekit-setup-/)
  assert.ok(Geometry.fileName("x".repeat(500), d, "png").length < 90)
})

test("fields: detection reads as a person would write it", () => {
  const f = Fields.detected(report)
  assert.equal(f.theme, "Tokyo Night"); assert.equal(f.font, "JetBrains Mono"); assert.equal(f.editor, "Neovim")
  assert.equal(f.shell, "Zsh"); assert.equal(f.wm, "Hyprland 0.56.2"); assert.equal(f.os, "Omarchy 4.6.1"); assert.equal(f.bar, "Archipelago")
  assert.equal(f.wallpaper, "Quattro"); assert.equal(f.cpu, "Intel Core i7-10850H"); assert.equal(f.memory, "31 GB"); assert.equal(f.gaps, "5 / 10 px")
})

test("fields: a missing or broken report gives blanks, not guesses", () => {
  for (const raw of [null, undefined, {}, [], "x", { theme: 5, plugins: "no", layers: null }]) {
    const f = Fields.detected(raw)
    assert.equal(f.terminal, ""); assert.equal(f.wm, "")
    assert.deepEqual(plain(Fields.plugins(raw, {}, {})), [])
    assert.deepEqual(plain(Fields.landmarks(raw, {})), [])
  }
})

test("privacy: paths, logins and addresses never become values", () => {
  for (const leak of ["/home/someone/x", "~/secret", "me@host.local", "192.168.1.20", "aa:bb:cc:dd:ee:ff", "file:///etc"]) assert.equal(Fields.safe(leak), "", leak)
  const f = Fields.detected({ ...report, terminal: "/home/someone/bin/term", icons: "someone@example.com", wallpaper: "/home/someone/Private/2-quattro.webp" })
  assert.ok(!JSON.stringify(f).includes("someone"))
  assert.ok(!JSON.stringify(Fields.landmarks(report, {})).includes("title"))
})

test("privacy: hardware is off until asked for", () => {
  const rows = Fields.rows(Fields.detected(report), {})
  assert.ok(rows.filter(r => r.hardware).every(r => !r.on))
})

test("fields: edits win, can be hidden, and are labelled as the user's", () => {
  const rows = Fields.rows(Fields.detected(report), { font: { v: "Berkeley Mono" }, os: { on: false }, bar: { v: "" } })
  const by = Object.fromEntries(rows.map(r => [r.id, r]))
  assert.equal(by.font.value, "Berkeley Mono"); assert.equal(by.font.source, "you"); assert.equal(by.font.detected, "JetBrains Mono")
  assert.equal(by.theme.source, "detected"); assert.equal(by.cursor.source, "missing")
  const shown = Fields.shown(rows).map(r => r.id)
  assert.ok(!shown.includes("os") && !shown.includes("bar") && shown.includes("font"))
})

test("plugins: unverified git remotes are not shared until checked", () => {
  const list = Fields.plugins(report, {}, {}), ticker = list.find(p => p.name === "Currency Ticker")
  assert.equal(ticker.url, ""); assert.equal(ticker.origin, "https://github.com/atomosdovini/omarchy-dolar-real")
  const after = Fields.plugins(report, {}, { [ticker.origin]: true }).find(p => p.name === "Currency Ticker")
  assert.equal(after.url, ticker.origin)
  assert.equal(list.find(p => p.name === "Private Thing").origin, "")
  assert.equal(list.find(p => p.name === "Disabled").on, false)
})

test("urls: only plain public ones", () => {
  assert.equal(Fields.publicUrl("https://github.com/a/b.git"), "https://github.com/a/b")
  for (const bad of ["http://github.com/a/b", "https://token@github.com/a/b", "git@github.com:a/b", "https://github.com/a/b;rm -rf", "https://github.com/a/b/../c", "https://evil.com/a/b", "javascript:alert(1)", "https://github.com/a/$(id)"]) assert.equal(Fields.publicUrl(bad), "", bad)
  for (const bad of ["https://x.com/a b", "https://x.com/`id`", "ftp://x.com", "https://user:pw@x.com/", "https://x.com/)[x](y"]) assert.equal(Share.httpUrl(bad), "", bad)
  assert.equal(Share.httpUrl("https://wallhaven.cc/w/abc123"), "https://wallhaven.cc/w/abc123")
})

test("landmarks: inside the screen, one per app, no invention", () => {
  const marks = Fields.landmarks(report, { terminal: "Alacritty", bar: "Archipelago" })
  assert.equal(marks[0].label, "Bar"); assert.equal(marks[0].value, "Archipelago")
  assert.equal(marks.filter(m => m.value === "Alacritty").length, 1)
  for (const m of marks) assert.ok(m.x >= 0 && m.x <= 1 && m.y >= 0 && m.y <= 1)
})

const setup = (extra = {}) => ({
  title: "Night shift", author: "", note: "", credit: true, version: "1.0.0", wallpaperUrl: "https://wallhaven.cc/w/abc", themeUrl: "",
  rows: Fields.shown(Fields.rows(Fields.detected(report), {})), plugins: Fields.plugins(report, {}, {}).filter(p => p.on),
  palette: Palette.parse(report.colors), ...extra
})

test("share: every format is complete and honours the credit switch", () => {
  for (const f of Share.FORMATS) {
    const on = Share.compose(f.id, setup()), off = Share.compose(f.id, setup({ credit: false }))
    assert.ok(on.includes("Tokyo Night"), f.id); assert.ok(on.includes("RiceKit")); assert.ok(!off.includes("RiceKit"), f.id)
    assert.ok(!/undefined|null|NaN/.test(on), f.id)
  }
  assert.ok(Share.compose("markdown", setup()).includes("[Archipelago](https://github.com/atomosdovini/omarchy-archipelago)"))
  assert.ok(Share.compose("discord", setup()).includes("(<https://github.com/"))
})

test("share: markup in names is escaped", () => {
  const s = setup({ title: "a [link](http://x) <img src=x> *b*" })
  const out = Share.compose("markdown", s)
  assert.ok(!/(?<!\\)<img/.test(out) && !out.includes("[link](http"))
})

test("setup file: round trip carries only public fields", () => {
  const rows = Fields.rows(Fields.detected(report), { cpu: { on: true } })
  const file = SetupFile.build(setup({ rows }))
  const text = JSON.stringify(file)
  assert.ok(!text.includes("i7-10850H") && !text.includes("/home") && !text.includes("omarchy-dolar-real"))
  const back = SetupFile.parse(text)
  assert.ok(back.ok); assert.equal(back.setup.setup.theme, "Tokyo Night"); assert.equal(back.setup.palette.colors.length, 6)
  const same = SetupFile.compare(back.setup, rows, Fields.plugins(report, {}, {}))
  assert.ok(same.fields.every(f => f.status === "same")); assert.ok(same.plugins.every(p => p.status === "installed"))
})

test("setup file: hostile input is rejected or stripped", () => {
  const base = { format: "ricekit-setup", version: 1 }
  for (const bad of ["", "{", "[]", "null", "5", JSON.stringify({ version: 1 }), JSON.stringify({ ...base, version: 99 }), JSON.stringify({ ...base, version: "1" }), JSON.stringify({ ...base, version: -1 }), " ".repeat(70000)]) assert.equal(SetupFile.parse(bad).ok, false)
  const r = SetupFile.parse(JSON.stringify({
    ...base, name: "x\u0000\u202e<b>y</b>\n" + "z".repeat(500), run: "rm -rf ~", setup: { theme: { a: 1 }, font: "/home/me/font", bar: "$(id)", evil: "x" },
    links: { theme: "javascript:alert(1)", wallpaper: "https://ok.example/w" }, palette: { background: "red", foreground: "#fff" },
    plugins: [{ id: "../../x" }, { id: "good.one", name: "Good", repository: "https://github.com/a/b;reboot" }, { id: "good.one" }, null, 5, { id: "good.two", repository: "https://github.com/a/two" }]
  }))
  assert.ok(r.ok)
  const s = plain(r.setup)
  assert.ok(s.name.length <= 80 && !/[\u0000-\u001f\u202e]/.test(s.name))
  assert.deepEqual(s.setup, { bar: "$(id)" }); assert.deepEqual(s.links, { wallpaper: "https://ok.example/w" }); assert.equal(s.palette, null)
  assert.deepEqual(s.plugins.map(p => [p.id, p.url]), [["good.one", ""], ["good.two", "https://github.com/a/two"]]); assert.equal(s.dropped, 4)
  assert.ok(!("run" in s))
  const c = SetupFile.compare(r.setup, [], [])
  assert.equal(SetupFile.installText(c), "omarchy plugin add https://github.com/a/two.git --enable")
  assert.ok(SetupFile.parse('{"format":"ricekit-setup","version":1,"__proto__":{"polluted":1}}').ok); assert.equal({}.polluted, undefined)
})

test("setup file: the example validates", () => {
  const r = SetupFile.parse(readFileSync(new URL("examples/night-shift.ricekit.json", root), "utf8"))
  assert.ok(r.ok); assert.equal(r.setup.dropped, 0)
})

test("document: saved settings are checked before use", () => {
  assert.deepEqual(plain(Doc.restore(null)), plain(Doc.defaults()))
  const d = Doc.restore({ template: "../evil", aspect: "4:5", pad: 99, radius: "x", shotScale: 50, redactions: [{ x: 0 }], title: "kept?", fields: [], format: "exe", author: "a".repeat(900) })
  assert.equal(d.template, "studio"); assert.equal(d.aspect, "4:5"); assert.equal(d.pad, 1); assert.equal(d.radius, 0.35); assert.equal(d.shotScale, 1.4)
  assert.equal(d.redactions.length, 0); assert.equal(d.title, ""); assert.equal(d.format, "png"); assert.equal(d.author.length, 300)
  assert.equal(Doc.restore({ background: "image" }).background, "auto")
})

test("crop: marks move with the picture and leave with what was cut", () => {
  const right = { x: 0.5, y: 0, w: 0.5, h: 1 }
  assert.deepEqual(plain(Geometry.inCrop({ x: 0.75, y: 0.2 }, right)), { x: 0.5, y: 0.2 })
  assert.equal(Geometry.inCrop({ x: 0.3, y: 0.2 }, right), null)
  assert.deepEqual(plain(Geometry.outOfCrop(Geometry.inCrop({ x: 0.75, y: 0.2 }, right), right)), { x: 0.75, y: 0.2 })
  assert.deepEqual(plain(Geometry.inCrop({ x: 0.3, y: 0.2 }, null)), { x: 0.3, y: 0.2 })
})

test("document: pictures and covers are never remembered, unknown templates are refused", () => {
  const doc = Object.assign(plain(Doc.defaults()), { capture: "file:///a", before: "file:///b", redactions: [{ x: 0, y: 0, w: 1, h: 1, kind: "solid" }] })
  for (const keys of [Doc.STYLE_KEYS, Doc.REMEMBER_KEYS]) {
    const kept = plain(Doc.pick(doc, keys))
    for (const k of ["capture", "before", "live", "redactions", "beforeRedactions", "crop"]) assert.ok(!(k in kept), k)
  }
  assert.ok(Doc.known("card"))
  assert.ok(!Doc.known("cards"))
})
