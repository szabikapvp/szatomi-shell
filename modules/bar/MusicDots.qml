import QtQuick

import qs.config
import qs.services

// Columns of squares that follow what plays. A column is the loudness of a moment, the newest at the right
Row {
    id: root

    property color color: Colors.text
    // As many columns as fit in `room`, or the number asked for
    property real room: 0
    readonly property int cell: Settings.dot(dot) + spacing
    property int columns: room > 0 ? Math.max(1, Math.floor((room + spacing) / cell)) : 5
    property int rows: 5
    property int dot: 3
    property int gap: 1
    // Grows from the middle to both sides instead of from the bottom
    property bool middle: false
    spacing: Settings.dot(gap)

    // Told once when it starts and once when it stops, however often it comes and goes
    property bool watching: false
    function watch(on) {
        if (on == watching) return
        watching = on
        Playing.watchers += on ? 1 : -1
    }
    onVisibleChanged: watch(visible)
    Component.onCompleted: watch(visible)
    Component.onDestruction: watch(false)

    Repeater {
        model: root.columns
        Column {
            id: column
            required property int index
            readonly property real level: Playing.levels[Playing.levels.length - root.columns + index] ?? 0
            readonly property int on: Settings.still || !Playing.playing ? 1 : Math.max(1, Math.round(level * root.rows))
            spacing: root.spacing
            Repeater {
                model: root.rows
                Rectangle {
                    required property int index
                    width: Settings.dot(root.dot)
                    height: width
                    color: root.color
                    opacity: (root.middle ? Math.abs(index - (root.rows - 1) / 2) * 2 < column.on : root.rows - index <= column.on) ? 1 : 0.14
                }
            }
        }
    }
}
