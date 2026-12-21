import QtQuick

// Label over value, set in as many columns as the width allows.
Grid {
    id: root
    required property var s
    property var rows: s.shown
    property real size: 20
    property real cell: 200
    property color ink: s.roles.ink
    property color soft: s.roles.soft
    columns: Math.max(1, Math.min(rows.length, Math.floor((width + columnSpacing) / (cell + columnSpacing))))
    columnSpacing: 28
    rowSpacing: size * 1.1
    readonly property real column: (width - (columns - 1) * columnSpacing) / columns
    Repeater {
        model: root.rows
        Column {
            id: fact
            required property var modelData
            width: root.column
            spacing: root.size * 0.2
            Label { s: root.s; size: root.size * 0.86; color: root.soft; text: fact.modelData.label; width: parent.width }
            Label { s: root.s; size: root.size; color: root.ink; text: fact.modelData.value; width: parent.width }
        }
    }
}
