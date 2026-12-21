import QtQuick
import Quickshell.Io

// Runs one helper at a time and hands its answer to a callback. Arguments go
// to the program as they are; no shell ever sees them.
Process {
    id: root
    property var done: null
    property string input: ""
    readonly property bool busy: running

    function start(argv, callback, text) {
        if (running) return false
        done = callback
        input = text || ""
        stdinEnabled = input !== ""
        command = argv
        running = true
        return true
    }
    // Stops the program and forgets who was waiting for it.
    function cancel() { done = null; running = false }
    // The helpers answer with one JSON object.
    function ask(argv, callback, text) {
        return start(argv, function (out) {
            var r = null
            try { r = JSON.parse(out) } catch (e) {}
            callback(r && typeof r === "object" ? r : { error: "The helper did not answer." })
        }, text)
    }
    onStarted: if (input !== "") { write(input); stdinEnabled = false }
    stdout: StdioCollector { id: out; waitForEnd: true }
    onExited: Qt.callLater(function () {
        var d = root.done
        root.done = null
        if (d) d(out.text)
    })
}
