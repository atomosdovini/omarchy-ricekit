import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Ui as Ui
import "services"
import "studio"
import "host"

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
    // Nothing is captured, shown or drawn unless the session is known to be
    // unlocked. The host's own state closes RiceKit the moment it changes; it
    // reaches an overlay through the bar button, and directly once the shell
    // provides it. The helper's watcher covers a bar without the button.
    readonly property bool hostLocked: Host.sessionLocked || !!(shell && shell.sessionLocked)
    onHostLockedChanged: if (hostLocked) seal(true)
    property bool locked: true

    readonly property string helpers: decodeURIComponent(Qt.resolvedUrl("helpers").toString().replace(/^file:\/\//, ""))
    property string monitor: ""
    property bool trace: false
    property real t0: 0
    function log(what) { if (trace) console.info("[ricekit]", what, Date.now() - t0, "ms") }

    function open(payloadJson) {
        if (opened) return
        if (hostLocked) { Qt.callLater(dismiss); return }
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
        first = p.mode === "region" || p.mode === "all" ? p.mode : "monitor"
    }
    // The watcher has established that the session is unlocked.
    property string first: ""
    function begin() {
        if (!opened || hostLocked) return seal(true)
        locked = false
        // A picture of the desktop is taken before anything of RiceKit is on it.
        capture.start(function () { root.grab(root.first, root.monitor) })
    }
    function close() {
        if (opened) settings.save(studio.doc)
        window.shown = false
        opened = false
        locked = true
    }
    // The session was locked, or might be: stop a capture on its way, let go of every
    // picture, delete the private files and close.
    function seal(known) {
        if (!opened) return
        locked = true
        if (!known) Quickshell.execDetached(["notify-send", "-a", "RiceKit", "RiceKit", "RiceKit closed because it could not confirm that the session is unlocked."])
        away.stop()
        window.shown = false
        capture.end()
        studio.empty()
        dismiss()
    }
    // Every way back onto the screen goes through here.
    function show() { if (opened && !locked) window.shown = true }
    function dismiss() { if (shell) shell.hide(manifest ? manifest.id : "io.github.atomosdovini.ricekit"); else close() }

    function grab(mode, arg) {
        if (locked || !opened) return
        capture.grab(mode, arg, function (url) {
            // The lock may have come while the helper was working.
            if (root.locked || !root.opened) return
            root.log("captured")
            studio.taken = new Date()
            studio.take(url, mode === "monitor")
            root.show()
        }, function () { if (studio.captureUrl === "") root.dismiss(); else root.show() })
    }
    // Screens are captured with the studio out of the way.
    function again(mode, arg) {
        if (capture.busy || locked) return
        if (mode === "file" || mode === "clipboard") return grab(mode, arg)
        if (mode === "monitor") { arg = arg || monitor; monitor = arg }
        // The theme or the windows may have changed since the last one.
        detector.detect(monitor)
        window.shown = false
        away.next = function () { root.grab(mode, arg) }
        away.start()
    }
    Timer { id: away; property var next; interval: 220; onTriggered: next() }

    Session { id: capture; helpers: root.helpers; watching: root.opened; onFailed: function (m) { root.report(m) } onUnlocked: root.begin(); onLocked: function (known) { root.seal(known) } }
    Detector { id: detector; helpers: root.helpers; onFailed: function (m) { studio.fail(m) } onReadyChanged: root.log("detected") }
    Store { id: settings }
    // Before the studio is up, a message has to go through the desktop.
    function report(message) {
        if (locked || !opened) return
        if (studio.captureUrl !== "") { root.show(); studio.fail(message); return }
        Quickshell.execDetached(["notify-send", "-a", "RiceKit", "RiceKit", message])
        dismiss()
    }

    Ui.OverlayWindow {
        id: window
        shownKeyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "ricekit"
        onContentRevealedChanged: if (contentRevealed) { root.log("visible"); studio.redraw(); start.restart() }
        // The picture decodes on another thread. Enter once both are here.
        readonly property bool go: contentRevealed && studio.shot.ready
        onGoChanged: if (go) start.restart()
        Timer { id: start; interval: 16; onTriggered: if (window.go) { studio.enter(); studio.sink(); root.log("entered") } }
        Studio {
            id: studio
            anchors.fill: parent
            // A lock screen takes the keyboard away from every other window.
            Window.onActiveChanged: if (!Window.active) capture.look()
            session: capture; setup: detector; store: settings
            helpers: root.helpers
            locked: root.locked
            density: window.devicePixelRatio
            version: root.manifest && root.manifest.version ? root.manifest.version : "1.0.0"
            onQuit: root.dismiss()
            onRecapture: function (mode, arg) { root.again(mode, arg) }
            onRendered: function (ms) { if (root.trace) console.info("[ricekit]", "exported", studio.pixels.w + "x" + studio.pixels.h, ms, "ms") }
        }
    }
}
