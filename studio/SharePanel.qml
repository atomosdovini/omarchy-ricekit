import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons
import "../models/Share.js" as Share

Scroll {
    id: root
    required property var st
    readonly property var d: st.doc

    Section {
        title: "Picture"
        Choice { width: parent.width; label: "Size"; value: root.d.size; options: [{ id: "1080", label: "1080p" }, { id: "1440", label: "1440p" }, { id: "4k", label: "4K" }]; onPicked: function (id) { root.st.set("size", id) } }
        Choice { width: parent.width; label: "Format"; value: root.d.format; options: [{ id: "png", label: "PNG" }, { id: "jpg", label: "JPEG" }, { id: "webp", label: "WebP" }]; onPicked: function (id) { root.st.set("format", id) } }
        Row {
            width: parent.width; spacing: 6
            Entry { width: parent.width - pick.width - 6; value: root.d.folder; placeholderText: "Pictures/RiceKit"; label: "Folder"; onEdited: function (t) { root.st.set("folder", t.trim()) } }
            Btn { id: pick; icon: "󰉋"; tip: "Choose folder"; onPressed: root.st.pickFolder() }
        }
        Txt { width: parent.width; dim: true; text: root.st.pixels.w + " × " + root.st.pixels.h + " px" }
        Txt { width: parent.width; wrapMode: Text.WordWrap; text: "Look over the picture before you post it. RiceKit does not find private text for you." }
    }

    Section {
        title: "Post"
        trailing: [ Btn { quiet: true; text: "Rewrite"; visible: root.st.postEdited; onPressed: root.st.postEdited = false } ]
        Choice { width: parent.width; label: "Text for"; value: root.d.textFormat; options: Share.FORMATS; onPicked: function (id) { root.st.postEdited = false; root.st.set("textFormat", id) } }
        Rectangle {
            width: parent.width; height: Math.min(Commons.Style.space(210), Math.max(Commons.Style.space(90), post.implicitHeight + 16))
            color: Qt.alpha(Commons.Color.foreground, 0.05); radius: Commons.Style.cornerRadius
            border.width: post.activeFocus ? 2 : 0; border.color: Commons.Color.accent
            Flickable {
                id: view
                anchors.fill: parent; anchors.margins: 8; clip: true; contentWidth: width; contentHeight: post.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    id: post
                    width: view.width
                    textFormat: TextEdit.PlainText; wrapMode: TextEdit.Wrap; selectByMouse: true; activeFocusOnTab: true
                    font.family: Commons.Style.font.family; font.pixelSize: Commons.Style.font.bodySmall
                    color: Commons.Color.foreground; selectionColor: Commons.Color.accent; selectedTextColor: Commons.Color.background
                    readonly property string written: root.st.postText
                    onWrittenChanged: if (!root.st.postEdited) text = written
                    Component.onCompleted: text = root.st.postEdited ? root.st.postDraft : written
                    Connections { target: root.st; function onPostEditedChanged() { if (!root.st.postEdited) post.text = post.written } }
                    onTextChanged: if (activeFocus) { root.st.postDraft = text; if (text !== written) root.st.postEdited = true }
                    onCursorRectangleChanged: if (activeFocus) view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, Math.max(cursorRectangle.y + cursorRectangle.height - view.height, Math.min(view.contentY, cursorRectangle.y))))
                    Keys.onTabPressed: nextItemInFocusChain(true).forceActiveFocus()
                    Accessible.name: "Post text"
                }
            }
        }
        Btn { text: "Copy text"; onPressed: root.st.copyText(post.text) }
    }

    Section {
        title: "Links"
        Entry { width: parent.width; value: root.d.themeUrl; placeholderText: "Theme link (https)"; label: "Theme link"; onEdited: function (t) { root.st.set("themeUrl", t.trim()) } }
        Entry { width: parent.width; value: root.d.wallpaperUrl; placeholderText: "Wallpaper link (https)"; label: "Wallpaper link"; onEdited: function (t) { root.st.set("wallpaperUrl", t.trim()) } }
        Txt { visible: (root.d.themeUrl !== "" && !Share.httpUrl(root.d.themeUrl)) || (root.d.wallpaperUrl !== "" && !Share.httpUrl(root.d.wallpaperUrl)); width: parent.width; wrapMode: Text.WordWrap; color: Commons.Color.urgent; text: "A link must be a complete https address." }
    }

    Section {
        title: "Steal my setup"
        Txt { width: parent.width; dim: true; wrapMode: Text.WordWrap; text: "A small file that lets someone compare your setup with theirs. It holds names and public links, and never installs anything." }
        Flow {
            width: parent.width; spacing: 6
            Btn { text: "Save setup file"; onPressed: root.st.saveSetup() }
            Btn { text: "Open one"; onPressed: root.st.pickSetup() }
        }
    }
}
