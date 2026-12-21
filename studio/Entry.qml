import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui

// A text field that follows `value` until the user types in it.
Ui.TextField {
    id: root
    property string value: ""
    property string label: ""
    signal edited(string text)
    height: Commons.Style.space(30)
    maximumLength: 300
    // The kit's placeholder is as strong as typed text on light themes.
    placeholderTextColor: Qt.alpha(Commons.Color.foreground, 0.5)
    onValueChanged: if (text !== value) { text = value; if (!activeFocus) cursorPosition = 0 }
    // An unfocused field shows how its text begins.
    onActiveFocusChanged: if (!activeFocus) cursorPosition = 0
    Component.onCompleted: { text = value; cursorPosition = 0 }
    onTextEdited: edited(text)
    Accessible.name: label || placeholderText
}
