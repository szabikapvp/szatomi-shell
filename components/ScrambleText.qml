import QtQuick

import qs.config

// Text that passes through ASCII characters and settles from left to right. Call play(), or set `follow` to play when
// the text changes. The real text keeps its place, so the width never changes
StyledText {
    id: root

    property bool follow: false
    readonly property string signs: "#/+=:*<>%&"
    property int step: -1
    readonly property int steps: Math.min(12, 5 + text.length * 0.5)

    onTextChanged: if (follow) play()

    function play() {
        if (Settings.still || text == "") return
        step = 0
        ticker.restart()
    }

    // At most 12 steps of 35 ms, so it is over in 420
    Timer {
        id: ticker
        interval: 35
        repeat: true
        onTriggered: if (++root.step >= root.steps) {
            stop()
            root.step = -1
        }
    }

    Repeater {
        model: root.step >= 0 ? root.text.length : 0

        // One cell per letter, over the hidden text
        Text {
            required property int index
            readonly property string letter: root.text[index]
            readonly property bool settled: root.step > 3 + index / root.text.length * (root.steps - 3)

            x: start.advanceWidth
            width: cell.advanceWidth
            height: root.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering
            textFormat: Text.PlainText
            font: root.font
            color: root.ink
            text: settled || letter == " " ? letter : root.signs[(index * 7 + root.step * 3) % root.signs.length]

            TextMetrics { id: start; font: root.font; text: root.text.slice(0, index) }
            TextMetrics { id: cell; font: root.font; text: letter }
        }
    }

    // The color letters are drawn in, while the text itself is hidden
    property color ink: quiet ? tone.muted : tone.text
    color: step >= 0 ? "transparent" : ink
}
