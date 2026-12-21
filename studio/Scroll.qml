import QtQuick
import qs.Commons as Commons

Flickable {
    id: root
    default property alias content: column.data
    clip: true
    contentWidth: width
    contentHeight: column.implicitHeight + Commons.Style.space(24)
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: column
        width: root.width - Commons.Style.space(10)
        spacing: Commons.Style.space(16)
        // Keyboard focus never leaves the visible part.
        function follow() {
            var f = root.Window.activeFocusItem
            for (var p = f; p; p = p.parent) if (p === column) {
                var y = f.mapToItem(column, 0, 0).y
                if (y < root.contentY) root.contentY = Math.max(0, y - 20)
                else if (y + f.height > root.contentY + root.height) root.contentY = Math.min(root.contentHeight - root.height, y + f.height + 20 - root.height)
                return
            }
        }
    }
    Connections { target: root.Window.window; function onActiveFocusItemChanged() { column.follow() } }
    Rectangle {
        visible: root.contentHeight > root.height
        parent: root
        x: root.width - 3; width: 3; radius: 2
        color: Qt.alpha(Commons.Color.foreground, 0.22)
        y: root.contentY / root.contentHeight * root.height
        height: Math.max(20, root.height * root.height / root.contentHeight)
    }
}
