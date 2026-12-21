import QtQuick
import "../render"

// The desktop and the parts it is made of, cut to one grid. Corners follow the
// user's own window rounding through the shared radius control.
Item {
    id: root
    required property var s
    property alias shot: shotBox
    readonly property real m: 28 + s.doc.pad * 44
    readonly property real g: 16
    readonly property real r: s.doc.radius * 34
    readonly property real iw: width - m * 2
    readonly property real ih: height - m * 2
    readonly property var facts: s.without(["theme", "font"])
    readonly property color tile: s.roles.surface
    readonly property real ratio: s.shotWidth / s.shotHeight

    component Tile: Rectangle { radius: root.r; color: root.tile; clip: true }

    // Wide: picture top left, palette down the right edge, facts underneath.
    // Tall: picture across the top, everything else in two columns below.
    readonly property real shotW: s.wide ? Math.max(iw * 0.58, Math.min(iw * 0.735, (ih * 0.80) * ratio)) : iw
    readonly property real shotH: Math.min(shotW / ratio, s.wide ? ih * 0.80 : ih * 0.56)
    readonly property real sideX: s.wide ? m + shotW + g : m
    readonly property real sideW: s.wide ? iw - shotW - g : (iw - g) * 0.44
    readonly property real underY: m + shotH + g
    readonly property real underH: height - m - underY

    Frame {
        id: shotBox
        x: root.m; y: root.m
        width: root.shotW; height: root.shotH
        source: root.s.texture
        radius: root.r
        // Trims to its cell when the capture is another shape; never stretches.
        cropRect: root.s.cover(root.s.shotWidth, root.s.shotHeight, width, height, root.s.doc.alignX, 0)
        strokeWidth: root.s.borderWidth
        stroke: root.s.borderColor
    }

    // Palette: the theme's hues as full-height stripes, its name on the ground.
    Tile {
        id: colours
        visible: root.s.doc.showPalette
        x: root.sideX
        y: root.s.wide ? root.m : root.underY
        width: root.sideW
        height: root.s.wide ? root.ih * 0.50 : root.underH * 0.56
        color: root.s.palette.background
        border.width: root.s.near(color, root.s.roles.ground) ? 1 : 0
        border.color: root.s.roles.line
        Label { id: tn; s: root.s; x: 24; y: 22; size: root.s.wide ? 28 : 34; width: parent.width - 48; wrapMode: Text.WordWrap; maximumLineCount: 2; font.weight: Font.Bold; lineHeight: 1.05; color: root.s.palette.foreground; text: root.s.title }
        Label { s: root.s; x: 24; anchors.top: tn.bottom; anchors.topMargin: 6; size: 19; color: root.s.readable(root.s.mix(root.s.palette.foreground, root.s.palette.background, 0.35), root.s.palette.background, 4.5); text: root.s.doc.author || root.s.palette.background; width: parent.width - 48 }
        Row {
            id: grainRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 24
            readonly property real h: Math.min(parent.height - tn.y - tn.height - 80, parent.width * 0.62)
            Repeater {
                model: root.s.palette.colors
                Grain { required property var modelData; color: modelData; height: grainRow.h; width: (colours.width - 44) / 6; tilt: 14 }
            }
        }
    }

    // Type specimen
    Tile {
        id: type
        x: root.sideX
        y: root.s.doc.showPalette ? colours.y + colours.height + root.g : colours.y
        width: root.sideW
        height: root.s.wide ? root.m + root.ih - y : root.height - root.m - y
        color: root.s.roles.accent
        readonly property color on: root.s.readable(root.s.roles.ground, root.s.roles.accent, 4.5)
        Label { id: aa; s: root.s; size: Math.min(type.height * 0.5, type.width * 0.52); x: 22; y: 6; color: type.on; text: "Aa"; font.weight: Font.Bold; font.letterSpacing: -size * 0.04 }
        Column {
            x: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 20
            width: parent.width - 48
            spacing: 4
            Label { s: root.s; size: 22; font.weight: Font.Bold; color: type.on; text: root.s.value("font") || "Monospace"; width: parent.width }
            Label { s: root.s; size: 19; color: type.on; text: "0O 1lI {} => != ~/"; width: parent.width }
        }
    }

    // Facts, then plugins
    Item {
        id: under
        x: root.s.wide ? root.m : root.sideX + root.sideW + root.g
        y: root.underY
        width: root.s.wide ? root.shotW : root.iw - root.sideW - root.g
        height: root.underH
        readonly property bool hasPlugins: root.s.featured.length > 0 && root.s.doc.showMeta
        Tile {
            id: factTile
            width: root.s.wide ? (under.hasPlugins ? (parent.width - root.g) * 0.62 : parent.width) : parent.width
            height: root.s.wide ? parent.height : (under.hasPlugins ? parent.height * 0.62 : parent.height)
            Facts {
                s: root.s
                rows: root.facts.slice(0, root.s.wide ? columns * Math.max(1, Math.floor((factTile.height - 10) / 58)) : Math.max(1, Math.floor((factTile.height - 24) / 84)))
                x: 26; width: parent.width - 52
                anchors.verticalCenter: root.s.wide ? parent.verticalCenter : undefined
                y: root.s.wide ? 0 : 28
                columns: root.s.wide ? 3 : 1
                size: root.s.wide ? 19 : 25
                rowSpacing: root.s.wide ? 14 : 22
                columnSpacing: 18
            }
        }
        Tile {
            id: plugTile
            visible: under.hasPlugins
            x: root.s.wide ? factTile.width + root.g : 0
            y: root.s.wide ? 0 : factTile.height + root.g
            width: parent.width - x
            height: parent.height - y
            Column {
                x: 26; width: parent.width - 52
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Repeater {
                    model: root.s.featured.slice(0, Math.max(1, Math.min(4, Math.floor((plugTile.height - 46) / (root.s.wide ? 34 : 40)))))
                    Row {
                        id: plug
                        required property var modelData
                        required property int index
                        spacing: 12
                        Grain { width: 10; height: 24; color: root.s.readable(root.s.palette.colors[plug.index % 6], root.s.roles.surface, 1.6); anchors.verticalCenter: parent.verticalCenter }
                        Label { s: root.s; size: root.s.wide ? 21 : 24; text: plug.modelData.name; width: Math.min(implicitWidth, plugTile.width - 74) }
                    }
                }
                Credit { s: root.s; size: 18; showAuthor: !root.s.doc.showPalette; topPadding: 2 }
            }
        }
    }
}
