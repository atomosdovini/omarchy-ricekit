import QtQuick

// Every piece of text in a showcase. Plain text only: some of it comes from
// other people's setup files and plugin manifests.
Text {
    property var s
    property real size: 22
    textFormat: Text.PlainText
    font.family: s ? s.fontFamily : "monospace"
    font.pixelSize: Math.max(1, Math.round(size * (s ? s.doc.textScale : 1)))
    color: s ? s.roles.ink : "white"
    elide: Text.ElideRight
    renderType: Text.QtRendering
}
