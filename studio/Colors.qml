import QtQuick
import qs.Commons as Commons
import "../models/Palette.js" as Palette
import "../render"

// The theme's own colours first, any other by hex.
Row {
    id: root
    property var swatches: []
    property string value: ""
    property string label: ""
    signal picked(string color)
    width: parent ? parent.width : 200
    height: Commons.Style.space(30)
    spacing: 1
    Repeater {
        model: root.swatches
        Item {
            id: cell
            required property var modelData
            readonly property bool on: Palette.hex(root.value, "") === modelData
            width: Commons.Style.space(19); height: parent.height
            activeFocusOnTab: true
            Keys.onSpacePressed: root.picked(modelData)
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Grain { anchors.centerIn: parent; width: parent.width; height: Commons.Style.space(cell.on ? 27 : area.containsMouse ? 25 : 21); color: cell.modelData; outline: cell.activeFocus ? Commons.Color.accent : Commons.Color.foreground; outlineWidth: cell.on || cell.activeFocus ? 2 : 0.7 }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(cell.modelData) }
        }
    }
    Item { width: 8; height: 1 }
    Entry {
        width: root.width - root.swatches.length * (Commons.Style.space(19) + 1) - 10
        value: root.value; placeholderText: "#hex"; label: root.label + " hex"; maximumLength: 7
        onEdited: function (t) { if (t === "" || Palette.isHex(t)) root.picked(t) }
    }
}
