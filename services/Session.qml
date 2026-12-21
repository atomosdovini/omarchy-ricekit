import QtQuick
import Quickshell

// The private folder a capture lives in, and the helper that fills it.
Item {
    id: root
    property string helpers
    property string dir: ""
    property int serial: 0
    readonly property alias busy: job.running
    signal failed(string message)

    function start(callback) {
        job.start([helpers + "/session.sh", "start"], function (out) {
            root.dir = out.trim()
            if (root.dir) callback()
            else root.failed("RiceKit could not create its private folder.")
        })
    }
    // callback(url). A cancelled region is not an error.
    function grab(mode, arg, callback, cancelled) {
        return job.ask([helpers + "/session.sh", "grab", dir, mode, arg || ""], function (r) {
            if (r.path) callback(root.url(r.path))
            else if (r.error === "cancelled") { if (cancelled) cancelled() }
            else { root.failed(r.error); if (cancelled) cancelled() }
        })
    }
    function hold(url, callback) { job.ask([helpers + "/session.sh", "hold", path(url)], function (r) { if (r.path) callback(root.url(r.path)); else root.failed(r.error) }) }
    function forget(callback) { job.ask([helpers + "/session.sh", "forget"], callback) }
    function frame() { return dir + "/frame." + (++serial) }
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }
    function path(url) { return decodeURIComponent(String(url).replace(/^file:\/\//, "")) }

    Job { id: job }
    // Outlives this item, so closing in the middle of a capture still cleans up.
    Component.onDestruction: if (dir) Quickshell.execDetached([helpers + "/session.sh", "clean", dir])
}
