import QtQuick

import qs.config

// A part of a whole as a row of squares: ten, five in the bar, sixteen for a wait
Row {
    id: root

    property real value: 0
    property int count: 10
    property int dot: 8
    property int gap: 2
    property color color: Colors.text
    // Anything above nothing has at least one square
    readonly property int on: value <= 0 ? 0 : Math.max(1, Math.min(count, Math.round(value * count)))

    spacing: Settings.dot(gap)

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            width: Settings.dot(root.dot)
            height: width
            color: root.color
            opacity: index < root.on ? 1 : 0.14
        }
    }
}
