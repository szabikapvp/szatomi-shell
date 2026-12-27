import QtQuick

import qs.config

// Columns of square dots, the newest on the right. As many columns as fit, never stretched. `values` are 0 to `limit`
Canvas {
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

    onValuesChanged: requestPaint()
    onInkChanged: requestPaint()
    onLimitChanged: requestPaint()
    onCellChanged: requestPaint()

    onPaint: {
        const context = getContext("2d")
        context.reset()
        const first = values.length - columns
        for (let x = 0; x < columns; x++) {
            const value = values[first + x] ?? 0
            const on = value <= 0 ? 0 : Math.max(1, Math.min(rows, Math.round(value / limit * rows)))
            context.fillStyle = now && x == columns - 1 ? Colors.accent : ink
            for (let y = 0; y < rows; y++) {
                context.globalAlpha = y < on ? 1 : 0.14
                context.fillRect(x * cell, (rows - 1 - y) * cell, square, square)
            }
        }
    }
}
