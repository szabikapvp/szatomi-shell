import QtQuick

import qs.config

// A password while it's typed: a sign for every letter, which keeps changing. The letters themselves are never drawn
Row {
    id: root

    property int count: 0
    property int size: Math.round(16 * Settings.textFactor)
    property color color: Colors.text
    readonly property string signs: "#/+=:*<>%&"
    property int step: 0

    Timer { running: root.visible && root.count > 0 && !Settings.still; interval: 120; repeat: true; onTriggered: root.step++ }

    Repeater {
        model: root.count
        Text {
            required property int index
            // Each changes at its own time
            readonly property int turn: Math.floor((root.step + index * 5) / (3 + index % 3))
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: Fonts.mono.name
            font.weight: 500
            font.variableAxes: ({ wght: 500 })
            font.pixelSize: root.size
            color: root.color
            text: root.signs[(index * 7 + turn * (3 + index % 4)) % root.signs.length]
        }
    }
}
