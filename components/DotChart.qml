import QtQuick

import qs.config

// Columns of square dots, the newest on the right. As many columns as fit, never stretched. `values` are 0 to `limit`.
// Made of rectangles, because a Canvas can be empty for a frame each time it's painted again
Item {
    id: root

    property var values: []
    property real limit: 100
    property int rows: 6
    property int dot: 6
    property int gap: 2
    property color ink: Colors.text
    // The newest column in the accent color, for the one chart of a view that shows what matters now
    property bool now: false
    readonly property int square: Settings.dot(dot)
    readonly property int cell: square + Settings.dot(gap)
    readonly property int columns: Math.max(0, Math.floor((width + Settings.dot(gap)) / cell))

    implicitHeight: rows * cell - Settings.dot(gap)

    Repeater {
        model: root.columns
        Item {
            id: column
            required property int index
            readonly property real value: root.values[root.values.length - root.columns + index] ?? 0
            readonly property int on: value <= 0 ? 0 : Math.max(1, Math.min(root.rows, Math.round(value / root.limit * root.rows)))
            x: index * root.cell

            Repeater {
                model: root.rows
                Rectangle {
                    required property int index
                    y: (root.rows - 1 - index) * root.cell
                    width: root.square
                    height: root.square
                    color: root.now && column.index == root.columns - 1 ? Colors.accent : root.ink
                    opacity: index < column.on ? 1 : 0.14
                }
            }
        }
    }
}
