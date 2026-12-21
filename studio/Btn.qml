import QtQuick
import qs.Commons as Commons

Press {
    id: root
    property string icon: ""
    property string text: ""
    property bool stretch: false
    implicitWidth: line.implicitWidth + Commons.Style.space(text ? 22 : 14)
    implicitHeight: Commons.Style.space(30)
    Accessible.name: text || tip
    readonly property color ink: primary ? (Commons.Color.accent.hslLightness > 0.55 ? "#0b0c0f" : "#ffffff") : Commons.Color.foreground
    Row {
        id: line
        anchors.centerIn: parent
        spacing: Commons.Style.space(7)
        Txt { visible: root.icon !== ""; text: root.icon; color: root.ink; font.pixelSize: Commons.Style.font.heading; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideNone }
        Txt { visible: root.text !== ""; text: root.text; color: root.ink; font.weight: root.primary ? Font.Bold : Font.Normal; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideNone }
    }
}
