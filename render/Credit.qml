import QtQuick

// The optional signature line: the author's own name, then a quiet "RiceKit".
Row {
    id: root
    required property var s
    property color ink: s.roles.soft
    property real size: 20
    property bool showAuthor: true
    spacing: size * 0.5
    visible: s.doc.credit || (showAuthor && s.doc.author !== "")
    Label { s: root.s; size: root.size; color: root.ink; text: root.s.doc.author; visible: root.showAuthor && text !== ""; anchors.verticalCenter: parent.verticalCenter }
    Label { s: root.s; size: root.size; color: root.ink; opacity: 0.5; text: "/"; visible: root.showAuthor && root.s.doc.author !== "" && root.s.doc.credit; anchors.verticalCenter: parent.verticalCenter }
    Mark { size: root.size * 0.95 * root.s.doc.textScale; color: root.ink; visible: root.s.doc.credit; anchors.verticalCenter: parent.verticalCenter }
    Label { s: root.s; size: root.size; color: root.ink; text: "RiceKit"; visible: root.s.doc.credit; anchors.verticalCenter: parent.verticalCenter }
}
