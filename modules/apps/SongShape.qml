import QtQuick

import qs.components
import qs.config
import qs.services

// The shape of the song in columns of squares, around a middle line. What was played is black. A click jumps there
Item {
    id: root

    readonly property int square: Settings.dot(6)
    readonly property int cell: square + Settings.dot(2)
    readonly property int rows: 7
    readonly property int columns: Math.max(1, Math.floor((width + Settings.dot(2)) / cell))
    readonly property int length: columns * cell - Settings.dot(2)
    property real held: -1
    readonly property real part: held >= 0 ? held : Music.duration > 0 ? Math.min(1, Music.position / Music.duration) : 0
    readonly property int reached: Math.round(part * columns)
    // How many squares each column has, always an odd number
    readonly property var highs: {
        const all = []
        for (let i = 0; i < columns; i++) {
            const from = Math.floor(i * Music.shape.length / columns), to = Math.max(from + 1, Math.floor((i + 1) * Music.shape.length / columns))
            let most = 0
            for (let k = from; k < to; k++) most = Math.max(most, Music.shape[k] ?? 0)
            all.push(1 + 2 * Math.round(most / 100 * (rows - 1) / 2))
        }
        return all
    }

    implicitHeight: rows * cell - Settings.dot(2) + Settings.space2 * 2
    Component.onCompleted: Music.wantsShape = true
    Component.onDestruction: Music.wantsShape = false
    onHighsChanged: picture.requestPaint()
    onReachedChanged: picture.requestPaint()
    Connections { target: Colors; function onDarkChanged() { picture.requestPaint() } }

    Canvas {
        id: picture
        y: Settings.space2
        width: root.length
        height: root.height - Settings.space2 * 2
        onPaint: {
            const context = getContext("2d")
            context.reset()
            for (let x = 0; x < root.columns; x++) {
                const high = root.highs[x] ?? 1
                context.fillStyle = x < root.reached ? Colors.text : Colors.faint
                for (let y = 0; y < high; y++) context.fillRect(x * root.cell, ((root.rows - high) / 2 + y) * root.cell, root.square, root.square)
            }
        }
    }

    Rectangle {
        visible: Music.current != null
        x: Math.round(root.part * root.length - width / 2)
        width: Settings.dot(2)
        height: parent.height
        color: Colors.accent
    }

    Dragging { active: root.held >= 0 }
    MouseArea {
        cursorShape: Music.seekable ? Qt.PointingHandCursor : Qt.ArrowCursor
        anchors.fill: parent
        enabled: Music.seekable
        preventStealing: true
        function at(x) { return Math.max(0, Math.min(1, x / root.length)) }
        onPressed: mouse => root.held = at(mouse.x)
        onPositionChanged: mouse => root.held = at(mouse.x)
        onReleased: { Music.seek(root.held * Music.duration); root.held = -1 }
        onCanceled: root.held = -1
    }
    Accessible.role: Accessible.Slider
    Accessible.name: "Position"
}
