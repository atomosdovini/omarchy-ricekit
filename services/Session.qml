import QtQuick
import Quickshell
import Quickshell.Io

// The private folder a capture lives in, and the helper that fills it.
Item {
    id: root
    property string helpers
    property string dir: ""
    property int serial: 0
    readonly property alias busy: job.running
    // While true, the session's lock is watched.
    property bool watching: false
    signal failed(string message)
    // The first answer after `watching`, then any answer but "unlocked".
    signal unlocked()
    signal locked(bool known)
    // Looks at the lock now instead of within the next second.
    function look() { if (watch.running) watch.write("\n") }

    function start(callback) {
        job.start([helpers + "/session.sh", "start"], function (out) {
            root.dir = out.trim()
            if (root.dir) callback()
            else root.failed("RiceKit could not create its private folder.")
        })
    }
    // Stops whatever is running and deletes the folder now.
    function end() {
        job.cancel()
        if (dir) Quickshell.execDetached([helpers + "/session.sh", "clean", dir])
        dir = ""
    }
    // callback(url). A cancelled region is not an error.
    function grab(mode, arg, callback, cancelled) {
        if (!dir) return false
        return job.ask([helpers + "/session.sh", "grab", dir, mode, arg || ""], function (r) {
            if (r.path) callback(root.url(r.path))
            else if (r.error === "locked" || r.error === "unknown") root.locked(r.error === "locked")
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
    Process {
        id: watch
        command: [root.helpers + "/session.sh", "watch"]
        running: root.watching
        stdinEnabled: true
        stdout: SplitParser { onRead: function (line) { if (line === "unlocked") root.unlocked(); else root.locked(line === "locked") } }
        // Without the watcher nobody would notice a lock.
        onExited: if (root.watching) root.locked(false)
    }
    // Outlives this item, so closing in the middle of a capture still cleans up.
    Component.onDestruction: end()
}
