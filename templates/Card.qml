import QtQuick
import QtQuick.Effects
import "../render"

// The Setup Card: a collectible for one setup. Its serial is computed from the
// theme and its colours, so the same rice always has the same number.
// On a wide page the card lies over the desktop it describes.
Item {
    id: root
    required property var s
    property var shot: s.wide ? desk : null
    readonly property real ch: s.wide ? height * 0.86 : Math.min(height * 0.90, width * 0.88 * 1.4)
    readonly property real cw: ch / 1.4
    readonly property real u: cw / 500

    // Whole names only: as many as fit, then a count.
    function names(list) {
        var out = [], used = 0
        for (var i = 0; i < list.length; i++) {
            used += list[i].name.length + 2
            if (i && used > 34) break
            out.push(list[i].name)
        }
        return out.join(", ") + (out.length < list.length ? " +" + (list.length - out.length) : "")
    }

    Shot {
        id: desk
        s: root.s
        visible: root.s.wide
        boxX: root.s.margin * 0.7
        boxY: root.s.margin * 0.7
        boxWidth: root.width - boxX - root.cw * 0.62 - root.s.margin * 0.7
        boxHeight: root.height - boxY * 2
    }

    Item {
        id: card
        width: 500; height: 700
        scale: root.u
        x: (root.s.wide ? root.width - root.cw - root.s.margin * 0.7 : (root.width - root.cw) / 2) - (width - root.cw) / 2
        y: (root.height - height) / 2
        rotation: root.s.wide ? 2.5 : 0
        readonly property color face: root.s.palette.background
        readonly property string faceHex: root.s.palette.background
        readonly property color ink: root.s.readable(root.s.palette.foreground, faceHex, 7)
        readonly property color soft: root.s.readable(root.s.mix(root.s.palette.foreground, faceHex, 0.35), faceHex, 4.5)
        readonly property var facts: root.s.without(["theme", "os"]).slice(0, 6)
        readonly property var plugins: root.s.doc.showMeta ? root.s.featured : []

        RectangularShadow { anchors.fill: parent; radius: 26; blur: 70; offset.y: 26; color: Qt.rgba(0, 0, 0, 0.75 * root.s.doc.shadow + 0.1); visible: !root.s.transparent }
        // The rim carries the theme's hues, like foil on a card's edge.
        Rectangle {
            anchors.fill: parent
            radius: 26
            antialiasing: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.00; color: root.s.palette.colors[0] || root.s.palette.accent }
                GradientStop { position: 0.20; color: root.s.palette.colors[1] || root.s.palette.accent }
                GradientStop { position: 0.40; color: root.s.palette.colors[2] || root.s.palette.accent }
                GradientStop { position: 0.60; color: root.s.palette.colors[3] || root.s.palette.accent }
                GradientStop { position: 0.80; color: root.s.palette.colors[4] || root.s.palette.accent }
                GradientStop { position: 1.00; color: root.s.palette.colors[5] || root.s.palette.accent }
            }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 10; radius: 17; color: card.face; antialiasing: true }

        Item {
            anchors.fill: parent
            anchors.margins: 32
            Label { id: name; s: root.s; size: 34; font.weight: Font.Bold; color: card.ink; text: root.s.title; width: parent.width - 60; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20 }
            Mark { size: 34; color: card.ink; grain: root.s.readable(root.s.palette.accent, card.faceHex, 2.5); anchors.right: parent.right; y: 5; visible: root.s.doc.credit }

            // The window onto the desktop, cropped to a landscape plate.
            Frame {
                id: art
                y: 58
                width: parent.width
                height: 258
                visible: !!root.s.texture
                source: root.s.texture
                radius: 8
                cropRect: root.s.cover(root.s.shotWidth, root.s.shotHeight, width, height, root.s.doc.alignX, 0)
                strokeWidth: 1; stroke: Qt.alpha(card.ink, 0.2)
            }
            // A setup file carries no picture, so its card shows a bowl's worth of colour.
            Rectangle {
                visible: !root.s.texture
                x: art.x; y: art.y; width: art.width; height: art.height
                radius: 8; clip: true; color: root.s.mix(root.s.palette.background, root.s.palette.foreground, 0.08)
                Repeater {
                    model: 6
                    Grain { required property int index; x: 8 + index * 66; y: 30; width: 90; height: 200; tilt: 30; color: root.s.palette.colors[index] || root.s.palette.accent }
                }
            }
            Row {
                id: grains
                visible: root.s.doc.showPalette
                anchors.horizontalCenter: parent.horizontalCenter
                y: art.y + art.height + 20
                Repeater {
                    model: root.s.swatches
                    Grain { required property var modelData; width: 54; height: 62; color: modelData; outline: card.soft; outlineWidth: root.s.near(modelData, card.faceHex) ? 1.6 : 0 }
                }
            }
            Grid {
                y: root.s.doc.showPalette ? grains.y + 80 : grains.y
                columns: 2
                columnSpacing: 20; rowSpacing: 10
                Repeater {
                    model: card.facts
                    Column {
                        id: fact
                        required property var modelData
                        width: 208
                        Label { s: root.s; size: 14; color: card.soft; text: fact.modelData.label; width: parent.width }
                        Label { s: root.s; size: 18; color: card.ink; font.weight: Font.Medium; text: fact.modelData.value; width: parent.width }
                    }
                }
            }
            Rectangle { width: parent.width; height: 1; y: parent.height - 34; color: Qt.alpha(card.ink, 0.18) }
            Label {
                s: root.s; size: 14; color: card.soft; anchors.bottom: parent.bottom
                width: parent.width - 120
                text: root.s.doc.author || (card.plugins.length ? root.names(card.plugins) : root.s.value("os"))
            }
            Label { s: root.s; size: 14; color: card.soft; anchors.bottom: parent.bottom; anchors.right: parent.right; text: "No. " + root.s.serial(); elide: Text.ElideNone }
        }
    }
    Credit { s: root.s; visible: root.s.wide && root.s.doc.credit; size: 19; showAuthor: false; x: desk.x; y: desk.y + desk.height + 22 }
}
