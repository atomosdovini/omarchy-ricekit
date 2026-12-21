import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.Commons as Commons

// A small file browser. The desktop's own dialog would open behind the studio.
Rectangle {
    id: root
    property string mode: "picture" // picture, setup or folder
    property string title: ""
    property string lastMode: ""
    property var callback: null
    readonly property string home: "file://" + Quickshell.env("HOME")
    signal closed()
    visible: false
    color: Commons.Color.background
    border.width: 1; border.color: Qt.alpha(Commons.Color.foreground, 0.18)
    radius: Commons.Style.cornerRadius
    MouseArea { anchors.fill: parent }

    function show(kind, heading, then) {
        mode = kind; title = heading; callback = then
        if (kind !== lastMode) files.folder = home + (kind === "picture" ? "/Pictures" : kind === "setup" ? "/Downloads" : "")
        lastMode = kind
        visible = true
        grid.currentIndex = 0
        grid.forceActiveFocus()
    }
    function finish(url) { visible = false; closed(); if (url && callback) callback(url) }
    function up() { if (String(files.parentFolder) !== "") files.folder = files.parentFolder }
    function choose(i) {
        if (i < 0 || i >= files.count) return
        var url = files.get(i, "fileUrl")
        if (files.get(i, "fileIsDir")) { files.folder = url; grid.currentIndex = 0 } else finish(String(url))
    }
    function plain(u) { return decodeURIComponent(String(u).replace(/^file:\/\//, "")) }

    FolderListModel {
        id: files
        showDirsFirst: true; showHidden: false; showFiles: root.mode !== "folder"; caseSensitive: false
        nameFilters: root.mode === "setup" ? ["*.json"] : ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        sortField: root.mode === "picture" ? FolderListModel.Time : FolderListModel.Name
    }
    Item {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Commons.Style.space(16) }
        height: Commons.Style.space(66)
        Txt { text: root.title; font.pixelSize: Commons.Style.font.heading; font.weight: Font.Bold }
        Row {
            anchors.right: parent.right; spacing: 6
            Btn { visible: root.mode === "folder"; primary: true; text: "Use this folder"; onPressed: root.finish(String(files.folder)) }
            Btn { text: "Cancel"; onPressed: root.finish("") }
        }
        Row {
            anchors.bottom: parent.bottom; spacing: 4
            Btn { icon: "󰅃"; tip: "Up one folder"; onPressed: root.up() }
            Btn { text: "Home"; onPressed: files.folder = root.home }
            Btn { text: "Pictures"; onPressed: files.folder = root.home + "/Pictures" }
            Btn { text: "Downloads"; onPressed: files.folder = root.home + "/Downloads" }
            Txt { text: root.plain(files.folder).replace(Quickshell.env("HOME"), "~"); dim: true; elide: Text.ElideMiddle; width: Math.min(implicitWidth, head.width - 330); leftPadding: 8; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    GridView {
        id: grid
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: Commons.Style.space(16) }
        clip: true; model: files; focus: true; boundsBehavior: Flickable.StopAtBounds
        cellWidth: width / Math.max(2, Math.floor(width / Commons.Style.space(150))); cellHeight: Commons.Style.space(118)
        Keys.onReturnPressed: root.choose(currentIndex)
        Keys.onEnterPressed: root.choose(currentIndex)
        Keys.onPressed: function (e) { if (e.key === Qt.Key_Backspace) { root.up(); e.accepted = true } }
        delegate: Item {
            id: cell
            required property int index
            required property string fileName
            required property url fileUrl
            required property bool fileIsDir
            width: grid.cellWidth; height: grid.cellHeight
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: Commons.Style.cornerRadius; color: Qt.alpha(Commons.Color.foreground, cell.GridView.isCurrentItem ? 0.16 : area.containsMouse ? 0.09 : 0) }
            Image { visible: !cell.fileIsDir && root.mode === "picture"; source: visible ? cell.fileUrl : ""; asynchronous: true; sourceSize.width: 220; fillMode: Image.PreserveAspectFit; anchors { fill: parent; margins: 10; bottomMargin: 28 } }
            Txt { visible: cell.fileIsDir || root.mode !== "picture"; text: cell.fileIsDir ? "󰉋" : "󰈙"; font.pixelSize: Commons.Style.font.displayLarge; color: Commons.Color.accent; anchors.centerIn: parent; anchors.verticalCenterOffset: -10; elide: Text.ElideNone }
            Txt { text: cell.fileName; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 9 } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; font.pixelSize: Commons.Style.font.bodySmall }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.choose(cell.index) }
        }
        Txt { visible: files.count === 0 && files.status === FolderListModel.Ready; anchors.centerIn: parent; dim: true; text: root.mode === "folder" ? "No folders in here." : "Nothing RiceKit can open in here." }
    }
}
