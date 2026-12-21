import QtQuick
import Quickshell
import Quickshell.Io
import "../models/Doc.js" as Doc

// Settings and presets, in ~/.local/state/ricekit. No picture is kept here
// except a "before" the user asked RiceKit to hold.
Item {
    id: root
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/ricekit"
    property var presets: []
    property string held: ""

    function read(view) { try { var j = JSON.parse(view.text()); return j && typeof j === "object" ? j : null } catch (e) { return null } }
    function load() {
        var p = read(presetFile)
        presets = Array.isArray(p) ? p.filter(function (x) { return x && typeof x.name === "string" && x.style }).slice(0, 40).map(function (x) { return { name: x.name.slice(0, 40), style: x.style } }) : []
        before.reload()
        return Doc.restore(read(settings))
    }
    function save(doc) { settings.setText(JSON.stringify(Doc.pick(doc, Doc.REMEMBER_KEYS), null, 2) + "\n") }
    function savePreset(name, doc) {
        name = name.trim().slice(0, 40)
        if (!name) return
        presets = presets.filter(function (p) { return p.name !== name }).concat([{ name: name, style: Doc.pick(doc, Doc.STYLE_KEYS) }])
        write()
    }
    function dropPreset(name) { presets = presets.filter(function (p) { return p.name !== name }); write() }
    function write() { presetFile.setText(JSON.stringify(presets, null, 2) + "\n") }

    FileView { id: settings; path: root.dir + "/settings.json"; blockLoading: true; printErrors: false; atomicWrites: true }
    FileView { id: presetFile; path: root.dir + "/presets.json"; blockLoading: true; printErrors: false; atomicWrites: true }
    FileView {
        id: before
        path: root.dir + "/before.png"
        printErrors: false
        onLoaded: root.held = "file://" + root.dir.split("/").map(encodeURIComponent).join("/") + "/before.png"
        onLoadFailed: root.held = ""
    }
}
