import QtQuick
import QtQuick.Effects
import "../render"

// The desktop as a lit screen in a dark room: turned slightly away, throwing
// the wallpaper's own colours onto the wall behind it.
Item {
    id: root
    required property var s
    property alias shot: shot
    readonly property real tilt: s.doc.tilt * 26
    readonly property bool auto: s.doc.background === "auto"
    readonly property color ink: auto ? "#f2f2f0" : s.roles.ink
    readonly property color soft: auto ? Qt.rgba(1, 1, 1, 0.66) : s.roles.soft

    Backdrop {
        anchors.fill: parent
        visible: root.auto
        source: root.auto ? root.s.wallpaper : ""
        opacity: 0.62
    }
    // The room falls off towards the edges, darkest where the words sit.
    Rectangle {
        anchors.fill: parent
        visible: root.auto
        gradient: Gradient {
            GradientStop { position: 0; color: "#8c050608" }
            GradientStop { position: 0.42; color: "#30050608" }
            GradientStop { position: 1; color: "#e6050608" }
        }
    }
    Item {
        id: stage
        anchors.fill: parent
        transform: Rotation {
            origin.x: stage.width * 0.5
            origin.y: shot.y + shot.height / 2
            axis { x: 0.22; y: 1; z: 0 }
            angle: root.tilt
        }
        // Light spilling from the panel.
        RectangularShadow {
            anchors.fill: shot
            radius: 30
            blur: 190
            spread: 10
            color: Qt.alpha(root.s.palette.accent, 0.30)
            visible: root.auto
        }
        Shot {
            id: shot
            s: root.s
            depth: 1.5
            readonly property real side: root.s.wide ? root.width * 0.135 : root.width * 0.075
            boxX: side - (root.s.doc.pad - 0.5) * -60
            boxWidth: parent.width - boxX * 2
            boxHeight: parent.height * (root.s.wide ? 0.70 : 0.62)
            boxY: root.s.wide ? parent.height * 0.085 : parent.height * 0.12
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.s.wide ? parent.height - height - parent.height * 0.055 : parent.height * 0.80 - height / 2
        spacing: 20
        Label {
            s: root.s
            size: root.s.wide ? 34 : 56
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.ink
            font.weight: Font.Bold
            text: root.s.title
            width: Math.min(implicitWidth, root.width * 0.84)
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 24
            Grains { s: root.s; size: root.s.wide ? 30 : 48; visible: root.s.doc.showPalette; anchors.verticalCenter: parent.verticalCenter }
            Credit { s: root.s; ink: root.soft; size: root.s.wide ? 19 : 24; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
