import QtQuick
import "../render"

// A page from a printed magazine: the theme inverted, its name as the headline,
// the desktop running off the outer edge like a full-bleed plate.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property real m: 40 + s.doc.pad * 48
    readonly property var facts: s.without(["theme"])
    readonly property var words: s.title.split(" ")
    // Break a multi-word name over two lines where there is height for it.
    readonly property string headline: words.length > 1 && (!s.wide || s.title.length > 26)
        ? words.slice(0, Math.ceil(words.length / 2)).join(" ") + "\n" + words.slice(Math.ceil(words.length / 2)).join(" ") : s.title
    readonly property color accent: s.readable(s.palette.accent, s.roles.ground, 3)

    // Folio line
    Item {
        id: folio
        x: root.m; y: root.m * 0.8
        width: parent.width - root.m * 2
        height: 28
        Label { s: root.s; size: 20; text: root.s.doc.subtitle || "The desktop issue"; width: parent.width * 0.6 }
        Label { s: root.s; size: 20; anchors.right: parent.right; text: (root.s.wide && root.s.doc.author ? root.s.doc.author + "  /  " : "") + Qt.formatDate(root.s.taken, "MMMM yyyy") }
    }
    Rectangle { x: root.m; width: parent.width - root.m * 2; height: 3; y: folio.y + folio.height + 14; color: root.s.roles.ink; id: rule }

    // The headline is set to fill the measure exactly.
    TextMetrics {
        id: measure
        font.family: root.s.fontFamily; font.weight: Font.ExtraBold; font.pixelSize: 100; font.letterSpacing: -4.5
        text: root.headline.split("\n").reduce(function (a, b) { return b.length > a.length ? b : a }, "")
    }
    readonly property real headSize: Math.min((width - m * 2) / Math.max(1, measure.advanceWidth) * 100, height * (s.wide ? 0.27 : 0.19))
    readonly property int headLines: headline.split("\n").length
    Text {
        id: head
        textFormat: Text.PlainText
        x: root.m - root.headSize * 0.05
        y: rule.y + root.headSize * 0.02
        height: root.headSize * (0.42 + 0.84 * root.headLines)
        text: root.headline
        color: root.s.roles.ink
        font.family: root.s.fontFamily
        font.weight: Font.ExtraBold
        font.pixelSize: Math.round(root.headSize)
        font.letterSpacing: -root.headSize * 0.045
        lineHeight: root.headSize * 0.9
        lineHeightMode: Text.FixedHeight
        renderType: Text.QtRendering
    }

    readonly property real plateY: head.y + head.height + (s.wide ? Math.max(0, 26 - headSize * 0.13) : 20)
    Shot {
        id: shot
        s: root.s
        styled: false
        radius: 0
        // Wide pages put the plate right and the notes left; tall ones stack.
        readonly property real inset: root.s.wide ? root.width * 0.315 : root.m
        boxWidth: root.width - inset - root.m
        boxHeight: root.s.wide ? root.height - root.plateY - root.m : root.height * 0.42
        boxX: inset + (root.s.wide ? (boxWidth - fit.w) / 2 : 0)
        boxY: root.plateY - (boxHeight - fit.h) / 2
    }

    // Notes, as many as the page has room for
    Item {
        id: page
        x: root.m
        y: root.s.wide ? shot.y : shot.y + shot.height + 40
        width: root.s.wide ? shot.x - root.m - 44 : root.width - root.m * 2
        height: root.s.wide ? shot.height : root.height - y - root.m
        Column {
            id: notes
            width: parent.width
            spacing: 22
            Label {
                s: root.s
                visible: text !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                maximumLineCount: 4
                size: root.s.wide ? 24 : 28
                lineHeight: 1.2
                text: root.s.doc.note
            }
            Column {
                width: parent.width
                Repeater {
                    model: root.facts.slice(0, Math.max(0, Math.floor((page.height - (root.s.doc.note ? 150 : 0) - (root.s.doc.showPalette || root.s.doc.credit ? 84 : 0)) / (root.s.wide ? 40 : 48))))
                    Item {
                        id: line
                        required property var modelData
                        width: parent.width
                        height: root.s.wide ? 40 : 48
                        Rectangle { width: parent.width; height: 1; color: root.s.roles.line }
                        Label { s: root.s; size: root.s.wide ? 19 : 23; color: root.s.roles.soft; text: line.modelData.label; anchors.verticalCenter: parent.verticalCenter }
                        Label { s: root.s; size: root.s.wide ? 19 : 23; text: line.modelData.value; anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; width: Math.min(implicitWidth, parent.width * 0.68); font.weight: Font.Medium }
                    }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            visible: root.s.doc.showPalette
            Grains { s: root.s; size: root.s.wide ? 46 : 60 }
        }
        Credit {
            s: root.s
            size: root.s.wide ? 19 : 22
            showAuthor: !root.s.wide
            anchors.bottom: parent.bottom
            anchors.right: parent.right
        }
    }
}
