import QtQuick
import Quickshell
import Quickshell.Wayland
import "repo/render"
import "repo/models/Doc.js" as Doc
import "repo/models/Palette.js" as Palette

// Renders every template with a marked area left open, covered three ways and
// cropped away. tests/redaction.sh looks for the mark in the results.
ShellRoot {
    id: root
    readonly property var area: ({ x: 0.48, y: 0.38, w: 0.34, h: 0.34 })
    readonly property var cases: [
        { name: "open", picture: "solid", redactions: [], crop: null },
        { name: "solid", picture: "solid", redactions: [Object.assign({ kind: "solid" }, area)], crop: null },
        { name: "pixel", picture: "lines", redactions: [Object.assign({ kind: "pixel" }, area)], crop: null },
        { name: "blur", picture: "lines", redactions: [Object.assign({ kind: "blur" }, area)], crop: null },
        { name: "crop", picture: "solid", redactions: [], crop: { x: 0, y: 0, w: 0.48, h: 1 } }
    ]
    readonly property var jobs: {
        var all = []
        cases.forEach(function (c) { Doc.TEMPLATES.forEach(function (t) { all.push({ test: c, template: t.id }) }) })
        return all
    }
    property int at: 0
    readonly property var job: jobs[at]

    PanelWindow {
        anchors { top: true; left: true; right: true; bottom: true }
        ShotSource { id: shot; source: Qt.resolvedUrl(root.job.test.picture + ".png"); redactions: root.job.test.redactions; crop: root.job.test.crop }
        Showcase {
            id: scene
            doc: Object.assign(Doc.defaults(), { template: root.job.template, credit: false, showPalette: false })
            palette: Palette.parse("background = \"#202020\"\nforeground = \"#dddddd\"\naccent = \"#8888ff\"\n")
            texture: shot.texture; shotWidth: shot.shotWidth; shotHeight: shot.shotHeight
            wallpaper: Qt.resolvedUrl("plain.png")
        }
    }
    Timer {
        id: settle
        running: true; interval: 400
        onTriggered: {
            if (!shot.ready) { restart(); return }
            shot.refresh(); grab.start()
        }
    }
    Timer {
        id: grab
        interval: 120
        onTriggered: scene.grabToImage(function (result) {
            result.saveToFile(Qt.resolvedUrl("out/" + root.job.test.name + "-" + root.job.template + ".png").toString().replace("file://", ""))
            if (root.at + 1 >= root.jobs.length) { Qt.quit(); return }
            var changed = root.jobs[root.at + 1].test !== root.job.test
            root.at++
            settle.interval = changed ? 300 : 60
            settle.start()
        }, Qt.size(1600, 900))
    }
}
