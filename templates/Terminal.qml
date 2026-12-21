import QtQuick
import "../render"

// What a fetch tool would print if it could print pictures. Everything sits on
// one character grid, in the terminal font.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property real m: 44 + s.doc.pad * 40
    readonly property real size: s.wide ? 23 : 26
    readonly property var facts: s.without(["theme"])
    readonly property int labelWidth: facts.reduce(function (w, r) { return Math.max(w, r.label.length) }, 0) + 2
    readonly property var hues: s.palette.colors
    function pad(text, n) { while (text.length < n) text += " "; return text }

    component Mono: Label { s: null; font.family: root.s.font; size: root.size * root.s.doc.textScale; elide: Text.ElideNone; color: root.s.roles.ink }

    // A bowl of rice, drawn on the character grid. Grains take the theme's colours.
    readonly property var grains: ["        , ; '       ", "     . ; ' , ; .    ", "   ' ; , : ; ' : ,  ", " , : ; ' , ; : ' ; ,"]
    // Width of each half-line of the bowl, in characters.
    readonly property var bowl: [20, 20, 19, 18, 17, 15, 12]

    Column {
        id: text
        x: root.m
        width: root.s.wide ? root.width * 0.265 : root.width - root.m * 2
        y: root.s.wide ? (root.height - bar.height - height) / 2 : root.m
        spacing: root.s.wide ? 26 : 24
        Row {
            Mono { text: "~ "; color: root.s.readable(root.hues[4], root.s.roles.ground, 3) }
            Mono { text: "❯ "; color: root.s.readable(root.hues[2], root.s.roles.ground, 3) }
            Mono { text: "ricekit" }
        }
        Flow {
            width: parent.width
            spacing: root.s.wide ? 26 : 56
            Column {
                Repeater {
                    model: root.grains
                    Row {
                        id: rice
                        required property string modelData
                        required property int index
                        Repeater {
                            model: rice.modelData.split("")
                            Mono {
                                required property string modelData
                                required property int index
                                text: modelData
                                font.weight: Font.Bold
                                color: root.s.readable(root.hues[(index * 5 + rice.index * 3) % 6], root.s.roles.ground, 2)
                            }
                        }
                    }
                }
                // Solid blocks on the character grid: block glyphs leave seams at large sizes.
                Item {
                    width: cell.advanceWidth * 20; height: cell.height * 0.5 * root.bowl.length
                    TextMetrics { id: cell; font: probe.font; text: "0" }
                    Mono { id: probe; visible: false }
                    Repeater {
                        model: root.bowl
                        Rectangle {
                            required property int index
                            required property int modelData
                            readonly property real step: cell.height * 0.5
                            antialiasing: false
                            x: Math.round((20 - modelData) / 2 * cell.advanceWidth); width: Math.round(modelData * cell.advanceWidth)
                            y: Math.round(index * step); height: Math.round((index + 1) * step) - y
                            color: root.s.roles.accent
                        }
                    }
                }
            }
            Column {
                topPadding: root.s.wide ? 6 : 0
                Mono { text: root.s.title; font.weight: Font.Bold; color: root.s.roles.accent; elide: Text.ElideRight; width: Math.min(implicitWidth, text.width * (root.s.wide ? 1 : 0.6)) }
                Mono { text: root.pad("", Math.min(26, root.s.title.length)).replace(/ /g, "─"); color: root.s.roles.soft }
                Repeater {
                    model: root.facts.slice(0, 10)
                    Row {
                        id: line
                        required property var modelData
                        Mono { text: root.pad(line.modelData.label, root.labelWidth); color: root.s.roles.accent }
                        Mono { text: line.modelData.value.slice(0, 24) }
                    }
                }
            }
        }
        // The colour test every fetch ends with.
        Row {
            visible: root.s.doc.showPalette
            Repeater {
                model: root.s.swatches
                Rectangle { required property var modelData; color: modelData; width: root.size * 1.8; height: root.size * 1.15; border.width: root.s.near(modelData, root.s.roles.ground) ? 1 : 0; border.color: root.s.roles.soft }
            }
        }
    }

    Shot {
        id: shot
        s: root.s
        boxX: root.s.wide ? text.x + text.width + 40 : root.m
        boxWidth: root.width - boxX - root.m
        boxHeight: root.s.wide ? root.height - bar.height - root.m * 2 : root.height - bar.height - text.y - text.height - 44 - root.m
        boxY: root.s.wide ? root.m : text.y + text.height + 44
        radius: Math.min(root.s.frameRadius, 12)
    }

    // A multiplexer's status line holds the credit.
    Rectangle {
        id: bar
        anchors.bottom: parent.bottom
        width: parent.width
        height: 46
        color: root.s.transparent ? "transparent" : root.s.roles.surface
        Rectangle {
            width: tab.implicitWidth + 36; height: parent.height
            color: root.s.roles.accent
            Mono { id: tab; anchors.centerIn: parent; size: 20; font.weight: Font.Bold; text: root.s.doc.author || "omarchy"; color: root.s.readable(root.s.roles.ground, root.s.roles.accent, 4.5) }
        }
        Mono { x: tab.implicitWidth + 60; anchors.verticalCenter: parent.verticalCenter; size: 20; text: "0:desktop*"; color: root.s.roles.ink }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter
            spacing: 26
            Credit { s: root.s; size: 20; showAuthor: false; anchors.verticalCenter: parent.verticalCenter }
            Mono { size: 20; text: root.s.dateText(); color: root.s.roles.soft; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
