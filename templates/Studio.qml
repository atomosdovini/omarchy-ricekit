import QtQuick
import "../render"

// The product shot. The caption hangs from the picture's own edges, so the two
// read as one object on the page.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property real m: s.margin
    readonly property bool stacked: !s.wide
    readonly property bool captioned: s.doc.showPalette || s.shown.length > 0 || s.doc.title !== "" || s.doc.credit || s.doc.author !== ""
    readonly property real captionHeight: captioned ? caption.height : 0
    readonly property real gap: captioned ? (stacked ? (s.tall ? 70 : 52) : 34) : 0

    // The brand on the page itself: three grains of the theme's own colour,
    // large enough to read as light rather than as decoration.
    Item {
        anchors.fill: parent
        clip: true
        visible: root.s.doc.background === "auto"
        readonly property real k: Math.max(parent.width, parent.height)
        Repeater {
            model: [
                { c: 5, x: -0.09, y: -0.10, h: 0.56, t: 38 },
                { c: 4, x: 0.80, y: -0.30, h: 0.52, t: 38 },
                { c: 0, x: 0.88, y: 0.02, h: 0.44, t: 38 }
            ]
            Grain {
                required property var modelData
                x: root.width * modelData.x; y: root.height * modelData.y
                height: parent.k * modelData.h; width: height * 0.4
                tilt: modelData.t
                color: root.s.mix(root.s.roles.ground, root.s.palette.colors[modelData.c], root.s.roles.dark ? 0.26 : 0.40)
            }
        }
    }

    Shot {
        id: shot
        s: root.s
        boxX: root.stacked ? root.m * 0.7 : root.m
        boxWidth: parent.width - boxX * 2
        boxHeight: parent.height - root.m * 1.5 - root.captionHeight - root.gap
        // Picture and caption are centred together, sitting a touch high.
        readonly property real used: s.contain(shotWidth, shotHeight, boxWidth, boxHeight).h
        boxY: (parent.height - used - root.gap - root.captionHeight) * 0.48 - (boxHeight - used) / 2
    }

    Item {
        id: caption
        visible: root.captioned
        // A narrow capture must not squeeze its caption.
        width: root.stacked ? shot.boxWidth : Math.max(shot.width, Math.min(900, parent.width - root.m))
        x: root.stacked ? shot.boxX : shot.x + (shot.width - width) / 2
        y: shot.y + shot.height + root.gap
        height: root.stacked ? tallCaption.height : wideCaption.height

        Item {
            id: wideCaption
            visible: !root.stacked
            width: parent.width
            height: 62
            Row {
                id: name
                spacing: 22
                height: parent.height
                Grains { s: root.s; size: 52; anchors.verticalCenter: parent.verticalCenter; visible: root.s.doc.showPalette }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Label { s: root.s; size: 28; font.weight: Font.Bold; text: root.s.title; width: Math.min(implicitWidth, caption.width * 0.36) }
                    Label { s: root.s; size: 20; color: root.s.roles.soft; text: root.s.doc.subtitle || root.s.value("os"); visible: text !== ""; width: Math.min(implicitWidth, caption.width * 0.36) }
                }
            }
            Row {
                anchors.right: parent.right
                height: parent.height
                spacing: 36
                Repeater {
                    model: root.s.without(["theme", "os", "wm", "shell"]).slice(0, Math.max(0, Math.floor((caption.width - name.width - credit.width - 36) / 226)))
                    Column {
                        id: fact
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Label { s: root.s; size: 18; color: root.s.roles.soft; text: fact.modelData.label }
                        Label { s: root.s; size: 20; text: fact.modelData.value; width: Math.min(implicitWidth, 190) }
                    }
                }
                Credit { id: credit; s: root.s; size: 19; anchors.bottom: parent.bottom; anchors.bottomMargin: 4 }
            }
        }

        Column {
            id: tallCaption
            visible: root.stacked
            width: parent.width
            spacing: root.s.tall ? 46 : 34
            Item {
                width: parent.width
                height: 84
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Label { s: root.s; size: root.s.tall ? 58 : 46; font.weight: Font.Bold; text: root.s.title; width: Math.min(implicitWidth, caption.width - 280) }
                    Label { s: root.s; size: 24; color: root.s.roles.soft; text: root.s.doc.subtitle || root.s.value("os"); visible: text !== "" }
                }
                Grains { s: root.s; size: root.s.tall ? 80 : 72; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: root.s.doc.showPalette }
            }
            Rectangle { width: parent.width; height: 1; color: root.s.roles.line; visible: facts.rows.length > 0 }
            Facts { id: facts; s: root.s; width: parent.width; size: root.s.tall ? 29 : 24; cell: root.s.tall ? 300 : 250; rows: root.s.without(["theme", "os"]).slice(0, root.s.tall ? 9 : 6); visible: rows.length > 0 }
            Credit { s: root.s; size: 22; anchors.right: parent.right }
        }
    }
}
