# Write a template

A template is one QML file in `templates/`. It gets the whole scene as `s`, draws itself, and works
in the preview, the thumbnail and the export without knowing which one it is in.

## A complete example

`templates/Polaroid.qml`:

```qml
import QtQuick
import "../render"

Item {
    id: root
    required property var s
    property alias shot: shot        // lets tools find the picture

    Rectangle {
        anchors.fill: shot
        anchors.margins: -24
        anchors.bottomMargin: -110
        color: "#f7f5f0"
    }
    Shot {
        id: shot
        s: root.s
        radius: 2
        boxX: root.s.margin + 24
        boxY: root.s.margin + 24
        boxWidth: root.width - boxX * 2
        boxHeight: root.height - boxY * 2 - 86
    }
    Label {
        s: root.s
        size: 34
        color: "#22201c"
        text: root.s.title
        anchors { top: shot.bottom; topMargin: 32; horizontalCenter: shot.horizontalCenter }
    }
}
```

Register it in `TEMPLATES` in `models/Doc.js`:

```js
{ id: "polaroid", name: "Polaroid", note: "An instant photo", aspect: "1:1" }
```

The file name is the id with a capital first letter. That is all: the strip, the number key and the
export pick it up.

## The scene

The scene always has the area of 1600 × 900 units, whatever its shape, so a size of 24 has the same
weight in a square and in a banner. Read `root.width` and `root.height`, and branch on `s.wide` and
`s.tall`.

| `s.` | |
|---|---|
| `title`, `themeName` | The user's title, or the theme's name |
| `shown` | Rows to print: `{ id, label, value }`. Empty when details are off |
| `value(id)` | One value, such as `value("font")` |
| `without([ids])` | `shown` minus some rows |
| `featured` | Plugins to print: `{ name, url, version }` |
| `palette` | `background`, `foreground`, `accent`, `colors` (six hues) |
| `swatches` | Background, the six hues, foreground |
| `roles` | Colors that are readable on this page: `ground`, `ink`, `soft`, `faint`, `line`, `surface`, `accent` |
| `margin`, `frameRadius`, `borderWidth`, `borderColor` | From the user's sliders |
| `doc` | Everything else the user chose |
| `texture`, `shotWidth`, `shotHeight` | The picture, already cropped and covered |
| `near(a, b)`, `readable(color, ground, contrast)`, `mix(a, b, t)` | Color help |

## Parts

`Shot` frames the picture and fits it in a box. `Frame` is the bare rounded picture, for crops of
your own. `Label` is text. `Grains` prints the palette, `Facts` prints rows, `Credit` prints the
handle and the credit, `Backdrop` blurs a wallpaper.

## Checklist

- Only draw the picture through `Shot`, `Frame` or `s.texture`. The original file is not covered.
- Take colors from `s.roles`. Check a light theme and a monochrome one.
- Respect `doc.showPalette`, `doc.showMeta` and `doc.credit`.
- Try 16:9, 1:1, 9:16 and 21:9, a portrait capture, no details at all, and a 60-character title.
- No animation, no timers, no network. A template is a still.
