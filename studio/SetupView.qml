import QtQuick
import Quickshell
import qs.Commons as Commons
import "../models/SetupFile.js" as SetupFile
import "../models/Doc.js" as Doc
import "../render"

// Someone else's setup file, drawn as a card and compared with this desktop.
// Nothing here installs or changes anything.
Item {
    id: root
    required property var st
    property var theirs: null
    signal closed()
    signal said(string text)
    readonly property var result: theirs ? SetupFile.compare(theirs, st.allRows, st.plugins) : { fields: [], plugins: [] }
    readonly property string commands: SetupFile.installText(result)
    readonly property int missing: result.plugins.filter(function (p) { return p.status === "missing" }).length

    Item {
        id: left
        width: parent.width * 0.44; height: parent.height
        Showcase {
            id: card
            visible: root.theirs !== null
            doc: Object.assign(Doc.defaults(), { template: "card", aspect: "card", background: "none", title: root.theirs ? root.theirs.name : "", author: root.theirs ? root.theirs.author : "", credit: true })
            palette: root.theirs && root.theirs.palette ? root.theirs.palette : root.st.setup.palette
            rows: root.result.fields.map(function (f) { return { id: f.id, label: f.label, value: f.theirs } })
            plugins: root.theirs ? root.theirs.plugins : []
            font: root.st.setup.font
            scale: Math.min(left.width / width, left.height / height)
            transformOrigin: Item.TopLeft
            x: (left.width - width * scale) / 2; y: (left.height - height * scale) / 2
        }
    }
    Scroll {
        anchors { left: left.right; leftMargin: Commons.Style.space(24); right: parent.right; top: parent.top; bottom: parent.bottom }
        Section {
            title: root.theirs ? root.theirs.name + (root.theirs.author ? " by " + root.theirs.author : "") : ""
            trailing: [ Btn { text: "Close"; onPressed: root.closed() } ]
            Txt { visible: text !== ""; width: parent.width; dim: true; wrapMode: Text.WordWrap; text: root.theirs ? root.theirs.description : "" }
            Txt { width: parent.width; dim: true; wrapMode: Text.WordWrap; text: "Written by whoever made the file. RiceKit has not checked it and changes nothing on your system." }
        }
        Section {
            title: "Theirs and yours"
            Repeater {
                model: root.result.fields
                Item {
                    id: f
                    required property var modelData
                    readonly property bool same: modelData.status === "same"
                    width: parent.width; height: Commons.Style.space(26)
                    Txt { width: parent.width * 0.2; text: f.modelData.label; dim: true; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: parent.width * 0.21; width: parent.width * 0.38; text: f.modelData.theirs; font.weight: f.same ? Font.Normal : Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: parent.width * 0.6; width: parent.width * 0.4; text: f.same ? "Same" : f.modelData.mine || "Not detected"; dim: true; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
        Section {
            title: "Plugins"
            Txt { visible: root.result.plugins.length === 0; dim: true; text: "None listed." }
            Repeater {
                model: root.result.plugins
                Item {
                    id: p
                    required property var modelData
                    width: parent.width; height: Commons.Style.space(32)
                    Txt { width: parent.width * 0.55; text: p.modelData.name; anchors.verticalCenter: parent.verticalCenter }
                    Txt { visible: p.modelData.status !== "missing"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; dim: true; text: p.modelData.status === "installed" ? "You have it" : "Installed, off" }
                    Btn { visible: p.modelData.status === "missing"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Marketplace"; tip: "Opens in your browser"; onPressed: { Quickshell.execDetached(["xdg-open", SetupFile.marketplaceUrl(p.modelData.id)]); root.said("Opened in your browser, behind RiceKit") } }
                }
            }
            Btn { visible: root.commands !== ""; text: "Copy install commands"; onPressed: { root.st.copy(root.commands); root.said("Copied. Read each plugin’s page before you run them") } }
            Txt { visible: root.missing > 0 && root.commands === ""; width: parent.width; dim: true; wrapMode: Text.WordWrap; text: "The file has no public link for the missing plugins. Look them up in the marketplace." }
        }
    }
}
