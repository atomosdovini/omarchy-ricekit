import QtQuick
import qs.Commons as Commons

// The surface under every control: hover, press and keyboard focus.
Rectangle {
    id: root
    property bool on: false
    property bool primary: false
    property bool quiet: false
    property alias hovered: area.containsMouse
    property string tip: ""
    signal pressed()
    activeFocusOnTab: enabled
    radius: Commons.Style.cornerRadius
    opacity: enabled ? 1 : 0.4
    readonly property color fg: Commons.Color.foreground
    color: primary ? (area.pressed ? Qt.darker(Commons.Color.accent, 1.15) : area.containsMouse ? Qt.lighter(Commons.Color.accent, 1.08) : Commons.Color.accent)
        : Qt.alpha(fg, area.pressed ? 0.20 : on ? 0.16 : area.containsMouse ? 0.10 : quiet ? 0 : 0.05)
    border.width: activeFocus ? 2 : 0
    border.color: primary ? fg : Commons.Color.accent
    Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }
    Keys.onSpacePressed: pressed()
    Keys.onReturnPressed: pressed()
    Keys.onEnterPressed: pressed()
    Accessible.role: Accessible.Button
    Accessible.name: tip
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pressed() }
    Rectangle {
        z: 100
        visible: opacity > 0
        opacity: area.containsMouse && root.tip !== "" ? 1 : 0
        Behavior on opacity { SequentialAnimation { PauseAnimation { duration: area.containsMouse ? 450 : 0 } NumberAnimation { duration: Commons.Style.duration(120) } } }
        anchors { top: parent.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
        width: label.implicitWidth + 16; height: label.implicitHeight + 10
        color: Commons.Color.tooltip.background; border.width: 1; border.color: Qt.alpha(root.fg, 0.25); radius: Commons.Style.cornerRadius
        Txt { id: label; anchors.centerIn: parent; text: root.tip; font.pixelSize: Commons.Style.font.bodySmall }
    }
}
