import QtQuick
import qs.Commons as Commons

// One of several. Wraps when it runs out of room; arrows move the choice.
Flow {
    id: root
    property var options: []
    property string value: ""
    property string label: ""
    signal picked(string id)
    spacing: 2
    activeFocusOnTab: true
    function step(d) {
        var i = options.findIndex(function (o) { return o.id === value })
        picked(options[(i + d + options.length) % options.length].id)
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Repeater {
        model: root.options
        Rectangle {
            id: chip
            required property var modelData
            readonly property bool on: modelData.id === root.value
            width: name.implicitWidth + Commons.Style.space(18); height: Commons.Style.space(26)
            radius: Commons.Style.cornerRadius
            color: on ? Commons.Color.foreground : Qt.alpha(Commons.Color.foreground, area.containsMouse ? 0.12 : 0.05)
            border.width: root.activeFocus && on ? 2 : 0; border.color: Commons.Color.accent
            Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }
            Txt { id: name; anchors.centerIn: parent; text: chip.modelData.label || chip.modelData.id; color: chip.on ? Commons.Color.background : Commons.Color.foreground; font.weight: chip.on ? Font.Bold : Font.Normal }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(chip.modelData.id) }
        }
    }
}
