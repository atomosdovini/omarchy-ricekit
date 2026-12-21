import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Ui as Ui
import "services"
import "studio"

// RiceKit's entry point. The shell loads this file when it is summoned and
// unloads it when it is dismissed, so nothing runs while it is closed.
//
//   omarchy-shell shell toggle io.github.atomosdovini.ricekit '{}'
//
// The payload may name a start: {"mode": "region"}, {"mode": "all"},
// {"monitor": "DP-1"} or {"template": "card"}. {"trace": true} logs timings.
Item {
    id: root
    property var shell: null
    property var manifest: null
    property string omarchyPath: ""
    property var service: null
    property bool opened: false

    readonly property string helpers: decodeURIComponent(Qt.resolvedUrl("helpers").toString().replace(/^file:\/\//, ""))
    property string monitor: ""
    property bool trace: false
    property real t0: 0
    function log(what) { if (trace) console.info("[ricekit]", what, Date.now() - t0, "ms") }

    function open(payloadJson) {
        if (opened) return
        t0 = Date.now()
        var p = {}
        try { p = JSON.parse(payloadJson || "{}") || {} } catch (e) {}
        trace = p.trace === true
        opened = true
        var focused = Hyprland.focusedMonitor
        monitor = typeof p.monitor === "string" && /^[A-Za-z0-9_.:-]{1,64}$/.test(p.monitor) ? p.monitor : focused ? focused.name : ""
        var doc = settings.load()
        studio.doc = doc
        if (typeof p.template === "string") studio.template(p.template.replace(/[^a-z]/g, ""))
        studio.past = []
        detector.detect(monitor)
        // A picture of the desktop is taken before anything of RiceKit is on it.
        capture.start(function () { root.grab(p.mode === "region" || p.mode === "all" ? p.mode : "monitor", monitor) })
    }
    function close() {
        if (opened) settings.save(studio.doc)
        window.shown = false
        opened = false
    }
    function dismiss() { if (shell) shell.hide(manifest ? manifest.id : "io.github.atomosdovini.ricekit"); else close() }

    function grab(mode, arg) {
        capture.grab(mode, arg, function (url) {
            root.log("captured")
            studio.taken = new Date()
            studio.imported = mode !== "monitor"
            studio.captureUrl = url
            if (window.shown) return
            window.shown = true
        }, function () { if (studio.captureUrl === "") root.dismiss(); else window.shown = true })
    }
    // Screens are captured with the studio out of the way.
    function again(mode, arg) {
        if (capture.busy) return
        studio.set("redactions", []); studio.set("crop", null)
        studio.past = []; studio.future = []
        if (mode === "file" || mode === "clipboard") return grab(mode, arg)
        if (mode === "monitor") { arg = arg || monitor; if (arg !== monitor) { monitor = arg; detector.detect(arg) } }
        window.shown = false
        away.next = function () { root.grab(mode, arg) }
        away.start()
    }
    Timer { id: away; property var next; interval: 220; onTriggered: next() }

    Session { id: capture; helpers: root.helpers; onFailed: function (m) { root.report(m) } }
    Setup { id: detector; helpers: root.helpers; onFailed: function (m) { studio.fail(m) } onReadyChanged: root.log("detected") }
    Store { id: settings }
    // Before the studio is up, a message has to go through the desktop.
    function report(message) {
        if (studio.captureUrl !== "") { window.shown = true; studio.fail(message); return }
        Quickshell.execDetached(["notify-send", "-a", "RiceKit", "RiceKit", message])
        dismiss()
    }

    Ui.OverlayWindow {
        id: window
        shownKeyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "ricekit"
        onContentRevealedChanged: if (contentRevealed) { root.log("visible"); start.restart() }
        // The picture decodes on another thread. Enter once both are here.
        readonly property bool go: contentRevealed && studio.shot.ready
        onGoChanged: if (go) start.restart()
        Timer { id: start; interval: 16; onTriggered: if (window.go) { studio.enter(); studio.sink(); root.log("entered") } }
        Studio {
            id: studio
            anchors.fill: parent
            session: capture; setup: detector; store: settings
            helpers: root.helpers
            density: window.devicePixelRatio
            version: root.manifest && root.manifest.version ? root.manifest.version : "1.0.0"
            onQuit: root.dismiss()
            onRecapture: function (mode, arg) { root.again(mode, arg) }
            onRendered: function (ms) { if (root.trace) console.info("[ricekit]", "exported", studio.pixels.w + "x" + studio.pixels.h, ms, "ms") }
        }
    }
}
