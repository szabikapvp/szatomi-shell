import QtQuick

import qs.config

// The small square that stands for a state. A live one blinks, one second on and one off
Item {
    id: root

    property string kind: "solid"
    property bool live: false
    property var tone: Colors.plain
    property bool lit: true

    implicitWidth: Settings.dot(8)
    implicitHeight: implicitWidth

    Rectangle {
        anchors.fill: parent
        visible: root.kind != "hatched" && root.lit
        radius: Settings.radiusMark
        color: root.kind == "red" ? Colors.accent : root.tone.text
    }

    Canvas {
        id: hatching
        anchors.fill: parent
        visible: root.kind == "hatched"
        readonly property color ink: root.tone.text
        onInkChanged: requestPaint()
        onPaint: {
            const context = getContext("2d")
            context.reset()
            context.strokeStyle = ink
            context.lineWidth = Settings.hairline
            for (let at = -height; at < width; at += Settings.dot(3)) {
                context.moveTo(at, height)
                context.lineTo(at + height, 0)
            }
            context.stroke()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.live && root.visible && !Settings.still
        onTriggered: root.lit = !root.lit
        onRunningChanged: root.lit = true
    }
}
