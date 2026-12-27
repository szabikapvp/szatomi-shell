import QtQuick

import qs.config
import qs.services

// Five columns of five squares that follow what plays
Row {
    id: root

    property color color: Colors.text
    spacing: Settings.dot(1)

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
        model: 5
        Column {
            id: column
            required property int index
            readonly property int on: Settings.still || !Playing.playing ? 1 : Math.max(1, Math.round(Playing.levels[index] * 5))
            spacing: Settings.dot(1)
            Repeater {
                model: 5
                Rectangle {
                    required property int index
                    width: Settings.dot(3)
                    height: width
                    color: root.color
                    opacity: 5 - index <= column.on ? 1 : 0.14
                }
            }
        }
    }
}
