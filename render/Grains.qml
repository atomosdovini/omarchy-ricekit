import QtQuick

// The theme's colours as a row of grains.
Row {
    id: root
    required property var s
    property real size: 40
    property var colors: s.swatches
    spacing: size * 0.16
    Repeater {
        model: root.colors
        Grain {
            required property var modelData
            width: root.size * 0.4
            height: root.size
            color: modelData
            // A colour that matches the page still needs an edge to be seen.
            outline: root.s.roles.soft
            outlineWidth: root.s.near(modelData, root.s.roles.ground) ? 1.5 : 0
        }
    }
}
