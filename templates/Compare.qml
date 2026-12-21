import QtQuick
import "../render"

// Two captures of one screen, cut along a seam. Until there is a "before", the
// template says so instead of inventing one.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property bool has: s.beforeTexture !== null && s.beforeWidth > 0
    readonly property string mode: s.doc.seamMode
    readonly property bool side: mode === "side"
    readonly property real m: s.margin * 0.9
    readonly property real foot: 58
    readonly property real seam: s.doc.seam
    readonly property bool row: s.wide

    component Tag: Rectangle {
        property string text
        width: t.implicitWidth + 28; height: t.implicitHeight + 14
        radius: Math.min(root.s.frameRadius, 8)
        color: root.s.roles.ground
        visible: text !== ""
        Label { id: t; s: root.s; anchors.centerIn: parent; size: 21; font.weight: Font.Bold; text: parent.text }
    }

    // After, whole, with before laid over one side of the seam.
    Shot {
        id: shot
        s: root.s
        boxX: root.side && root.row ? root.width / 2 + 12 : root.m
        boxY: root.side && !root.row ? (root.height - root.foot) / 2 + 12 : root.m * 0.9
        boxWidth: root.side && root.row ? root.width / 2 - root.m - 12 : root.width - root.m * 2
        boxHeight: root.side && !root.row ? (root.height - root.foot) / 2 - root.m * 0.6 : root.height - root.m * 1.7 - root.foot
    }
    Shot {
        id: beforeAlone
        s: root.s
        visible: root.side && root.has
        texture: root.s.beforeTexture
        shotWidth: root.s.beforeWidth; shotHeight: root.s.beforeHeight
        boxX: root.m
        boxY: root.m * 0.9
        boxWidth: shot.boxWidth; boxHeight: shot.boxHeight
    }
    Frame {
        id: before
        visible: !root.side && root.has
        x: shot.x; y: shot.y; width: shot.width; height: shot.height
        source: root.s.beforeTexture
        radius: shot.radius
        cropRect: root.s.cover(root.s.beforeWidth, root.s.beforeHeight, width, height, 0.5, 0)
        strokeWidth: root.s.borderWidth; stroke: root.s.borderColor
        seam: root.mode === "horizontal" ? Qt.vector4d(0, height * root.seam, 0, -1)
            : root.mode === "vertical" ? Qt.vector4d(width * root.seam, 0, -1, 0)
            : Qt.vector4d(width * root.seam, height / 2, -0.966, -0.259)
    }
    // The seam itself: a hairline of light, clipped to the frame.
    Item {
        x: shot.x; y: shot.y; width: shot.width; height: shot.height; clip: true
        visible: before.visible
        Rectangle {
            color: root.s.roles.ground
            antialiasing: true
            width: root.mode === "horizontal" ? parent.width : 6
            height: root.mode === "horizontal" ? 6 : parent.height * 1.3
            x: root.mode === "horizontal" ? 0 : parent.width * root.seam - 3
            y: root.mode === "horizontal" ? parent.height * root.seam - 3 : -parent.height * 0.15
            rotation: root.mode === "slant" ? 15 : 0
        }
    }
    Tag { text: root.s.doc.labelA; visible: root.has && text !== ""; x: (root.side ? beforeAlone.x : shot.x) + 22; y: (root.side ? beforeAlone.y + beforeAlone.height : root.mode === "horizontal" ? shot.y + height + 44 : shot.y + shot.height) - height - 22 }
    Tag { text: root.s.doc.labelB; visible: root.has && text !== ""; x: shot.x + shot.width - width - 22; y: shot.y + shot.height - height - 22 }
    Rectangle {
        visible: !root.has
        x: shot.x; y: shot.y; width: shot.width * 0.5; height: shot.height
        color: root.s.roles.surface
        Label { s: root.s; anchors.centerIn: parent; width: parent.width * 0.8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; size: 26; color: root.s.roles.soft; text: "Choose a “before” picture" }
    }

    Item {
        id: footer
        x: root.side ? root.m : shot.x; width: root.side ? root.width - root.m * 2 : shot.width; height: root.foot
        y: root.side && !root.row ? root.height - root.m * 0.62 - height / 2 - 18 : shot.y + shot.height + 26
        Row {
            spacing: 20; height: parent.height
            Grains { id: grains; s: root.s; size: 46; visible: root.s.doc.showPalette; anchors.verticalCenter: parent.verticalCenter }
            Label { s: root.s; size: 28; font.weight: Font.Bold; text: root.s.title; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, footer.width - (grains.visible ? grains.width + 20 : 0) - (credit.visible ? credit.width + 40 : 0)) }
        }
        Credit { id: credit; s: root.s; size: 20; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
    }
}
