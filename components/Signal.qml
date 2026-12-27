import QtQuick

import qs.config

// The strength of a network: four steps of small squares. Steps you don't have are faint
Row {
    id: root

    property int strength: 0
    property color color: Colors.text
    readonly property int steps: strength <= 0 ? 0 : Math.max(1, Math.ceil(strength / 25))
    spacing: Settings.dot(1)

    Repeater {
        model: 4
        Column {
            id: step
            required property int index
            anchors.bottom: parent.bottom
            spacing: Settings.dot(1)
            Repeater {
                model: step.index + 1
                Rectangle { width: Settings.dot(4); height: width; color: root.color; opacity: step.index < root.steps ? 1 : 0.14 }
            }
        }
    }
}
