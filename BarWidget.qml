import QtQuick
import Quickshell
import qs.Ui as Ui
import qs.Commons as Commons
import "render"
import "host"

// Left click captures this screen, right click lets you draw a region.
Ui.BarWidget {
    id: root
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    Binding { target: Host; property: "sessionLocked"; value: !!root.bar && root.bar.sessionLocked === true; restoreMode: Binding.RestoreNone }
    // A button that goes away with its monitor must not leave the flag up.
    Component.onDestruction: Host.sessionLocked = false
    Ui.WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: " "
        labelVisible: false
        fixedWidth: root.vertical ? -1 : Commons.Style.bar.iconSlot
        fixedHeight: root.vertical ? Commons.Style.bar.iconSlot : -1
        tooltipText: "RiceKit"
        onPressed: function (b) {
            var mode = b === Qt.RightButton ? { mode: "region" } : {}
            Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "io.github.atomosdovini.ricekit", JSON.stringify(mode)])
        }
        Mark { anchors.centerIn: parent; size: Commons.Style.bar.iconSize + 2; color: button.foreground; scale: button.pressScale }
    }
}
