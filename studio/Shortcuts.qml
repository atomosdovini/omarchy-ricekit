import QtQuick
import qs.Commons as Commons

Rectangle {
    id: root
    signal closed()
    anchors.fill: parent
    color: Qt.alpha(Commons.Color.background, 0.86)
    MouseArea { anchors.fill: parent; onClicked: root.closed() }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, Commons.Style.space(560)); height: grid.implicitHeight + Commons.Style.space(92)
        color: Commons.Color.background; border.width: 1; border.color: Qt.alpha(Commons.Color.foreground, 0.2); radius: Commons.Style.cornerRadius
        Txt { x: Commons.Style.space(24); y: Commons.Style.space(20); text: "Keyboard"; font.pixelSize: Commons.Style.font.heading; font.weight: Font.Bold }
        Grid {
            id: grid
            x: Commons.Style.space(24); y: Commons.Style.space(56)
            columns: 2; columnSpacing: Commons.Style.space(24); rowSpacing: Commons.Style.space(9)
            Repeater {
                model: [["Enter, Ctrl S", "Export"], ["Ctrl C", "Copy the picture"], ["← →", "Previous, next template"], ["1 to 9", "Go to a template"], ["↑ ↓", "Previous, next shape"], ["Ctrl R", "Capture again"], ["Ctrl E", "Cover private parts, crop"], ["Space", "Hide the controls"], ["Ctrl Z, Ctrl Shift Z", "Undo, redo"], ["Tab", "Move through the controls"], ["Esc", "Back, then close"]].reduce(function (a, r) { return a.concat(r) }, [])
                Txt { required property string modelData; required property int index; text: modelData; dim: index % 2 === 1; font.weight: index % 2 ? Font.Normal : Font.Bold }
            }
        }
    }
}
