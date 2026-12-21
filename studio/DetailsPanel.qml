import QtQuick
import qs.Commons as Commons

Scroll {
    id: root
    required property var st
    readonly property var d: st.doc

    Section {
        title: "Words"
        Entry { width: parent.width; value: root.d.title; placeholderText: "Title: " + (root.st.byId.theme ? root.st.byId.theme.value || "My setup" : ""); label: "Title"; onEdited: function (t) { root.st.set("title", t) } }
        Entry { width: parent.width; value: root.d.subtitle; placeholderText: "Subtitle"; label: "Subtitle"; onEdited: function (t) { root.st.set("subtitle", t) } }
        Entry { width: parent.width; value: root.d.note; placeholderText: "Description"; label: "Description"; maximumLength: 280; onEdited: function (t) { root.st.set("note", t) } }
        Entry { width: parent.width; value: root.d.author; placeholderText: "Your handle (optional)"; label: "Author"; maximumLength: 60; onEdited: function (t) { root.st.set("author", t) } }
    }

    component Fact: Item {
        id: fact
        required property string modelData
        readonly property var row: root.st.byId[modelData] || ({ label: "", value: "", detected: "", source: "missing", on: false })
        width: parent ? parent.width : 200
        height: Commons.Style.space(32)
        Switch { id: sw; anchors.verticalCenter: parent.verticalCenter; on: fact.row.on; label: "Show " + fact.row.label; onToggled: root.st.showField(fact.modelData, !fact.row.on) }
        Txt { id: lab; x: Commons.Style.space(40); width: Commons.Style.space(70); anchors.verticalCenter: parent.verticalCenter; text: fact.row.label; dim: !fact.row.on }
        Entry {
            anchors { left: lab.right; right: tail.left; rightMargin: 2; verticalCenter: parent.verticalCenter }
            value: fact.row.value; label: fact.row.label; placeholderText: "Not detected"; opacity: fact.row.on ? 1 : 0.55
            onEdited: function (t) { root.st.editField(fact.modelData, t) }
        }
        Row {
            id: tail
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Btn { quiet: true; icon: "󰜉"; tip: "Back to detected"; enabled: fact.row.source === "you"; opacity: enabled ? 1 : 0; onPressed: root.st.resetField(fact.modelData) }
            Btn { quiet: true; icon: "󰅃"; tip: "Move up"; onPressed: root.st.moveField(fact.modelData, -1) }
        }
    }
    Section {
        title: "Setup"
        Repeater { model: root.st.fieldOrder.filter(function (id) { return !root.st.hardware[id] }); Fact {} }
    }
    Section {
        title: "Hardware"
        Txt { width: parent.width; dim: true; text: "Off until you turn it on." }
        Repeater { model: root.st.fieldOrder.filter(function (id) { return !!root.st.hardware[id] }); Fact {} }
    }
    Section {
        title: "Plugins"
        trailing: [ Btn { visible: root.st.unverified.length > 0; quiet: true; text: root.st.setup.checking ? "Checking…" : "Check links"; enabled: !root.st.setup.checking; onPressed: root.st.checkLinks() } ]
        Txt { width: parent.width; dim: true; wrapMode: Text.WordWrap; visible: root.st.unverified.length > 0; text: "Some links are not confirmed as public, so they are left out. Checking asks each host once." }
        Txt { visible: root.st.plugins.length === 0; dim: true; text: "No third-party plugins found." }
        Repeater {
            model: root.st.pluginIds
            Item {
                id: plug
                required property string modelData
                readonly property var p: root.st.pluginById[modelData] || ({ name: "", url: "", on: false, enabled: false })
                width: parent.width; height: Commons.Style.space(30)
                Switch { anchors.verticalCenter: parent.verticalCenter; on: plug.p.on; label: "Show " + plug.p.name; onToggled: root.st.showPlugin(plug.modelData, !plug.p.on) }
                Txt { x: Commons.Style.space(40); width: parent.width - x - note.width - 8; anchors.verticalCenter: parent.verticalCenter; text: plug.p.name; dim: !plug.p.on }
                Txt { id: note; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; dim: true; font.pixelSize: Commons.Style.font.bodySmall; text: !plug.p.enabled ? "off" : plug.p.url ? "linked" : "no link" }
            }
        }
    }
}
