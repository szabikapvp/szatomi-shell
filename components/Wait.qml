import QtQuick

import qs.config

// Eight squares around an empty middle, with a light running around them once in 960 ms. Shows up after 300 ms, so
// something quick never flashes it
Item {
    id: root

    property bool running: true
    property color color: Colors.text
    readonly property int dot: Settings.dot(6)
    readonly property int step: dot + Settings.dot(2)
    readonly property var path: [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2], [1, 2], [0, 2], [0, 1]]
    property int head: 0
    property bool due: false

    implicitWidth: step * 2 + dot
    implicitHeight: implicitWidth
    visible: running && due
    onRunningChanged: due = false

    Timer {
        interval: 300
        running: root.running && !root.due
        onTriggered: root.due = true
    }

    Timer {
        interval: 120
        repeat: true
        running: root.visible && !Settings.still
        onTriggered: root.head = (root.head + 1) % 8
    }

    Repeater {
        model: root.path
        Rectangle {
            required property var modelData
            required property int index
            readonly property int behind: (root.head - index + 8) % 8
            x: modelData[0] * root.step
            y: modelData[1] * root.step
            width: root.dot
            height: width
            color: root.color
            opacity: [1, 0.6, 0.32][behind] ?? 0.14
        }
    }
}
