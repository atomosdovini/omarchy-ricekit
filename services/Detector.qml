import QtQuick
import Quickshell
import Quickshell.Io
import "../models/Palette.js" as Palette
import "../models/Fields.js" as Fields

// What this desktop is made of. The theme is read at once, the rest arrives
// about half a second later from a helper.
Item {
    id: root
    property string helpers
    property var raw: null
    property var checked: ({})
    property bool ready: false
    readonly property bool checking: links.running
    readonly property string state: Quickshell.env("HOME") + "/.local/state/omarchy/current/"
    readonly property var palette: Palette.parse(raw && raw.colors ? raw.colors : colors.text())
    readonly property var found: raw ? Fields.detected(raw) : { theme: Fields.titleCase(name.text().trim()) }
    readonly property string font: raw && raw.font ? raw.font : "monospace"
    readonly property string wallpaper: raw && raw.wallpaper ? "file://" + raw.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
    signal failed(string message)

    property var next: null
    function detect(monitor) {
        // The latest request wins; an older answer would describe another screen.
        if (job.running) { next = monitor; return }
        job.ask([helpers + "/detect.sh", monitor || ""], function (r) {
            if (r.error) root.failed(r.error === "jq" ? "Install jq so RiceKit can read your setup." : "Your setup could not be read. You can still fill it in.")
            else root.raw = r
            root.ready = true
            if (root.next !== null) { var m = root.next; root.next = null; root.detect(m) }
        })
    }
    // Asks each host, signed out, whether the page is public. Only on request.
    function check(urls, callback) {
        links.start([helpers + "/check-links.sh"].concat(urls), function (out) {
            var ok = Object.assign({}, root.checked)
            var n = 0
            out.split("\n").forEach(function (u) { if (urls.indexOf(u) >= 0) { ok[u] = true; n++ } })
            root.checked = ok
            callback(n)
        })
    }
    Job { id: job }
    Job { id: links }
    FileView { id: colors; path: root.state + "theme/colors.toml"; blockLoading: true; printErrors: false }
    FileView { id: name; path: root.state + "theme.name"; blockLoading: true; printErrors: false }
}
