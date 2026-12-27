import QtQuick

import qs.config

// A quiet field of characters that fills a large empty area. They get denser near the pointer, every frame. `clear`
// leaves an empty ellipse in the middle, `still` is the picture for wallpapers with one denser area at the right, `drift` moves the field slowly by itself, only for the screensaver
Canvas {
    id: root

    property color ink: Colors.borderStrong
    property real clear: 0
    property bool drift: false
    property bool reacts: true
    property bool still: false
    property real zoom: 1
    readonly property real cellWidth: Math.max(1, 12 * Settings.textFactor * zoom)
    readonly property real cellHeight: Math.max(1, 19 * Settings.textFactor * zoom)
    readonly property int columns: Math.ceil(width / cellWidth)
    readonly property int rows: Math.ceil(height / cellHeight)
    readonly property int reach: 6
    property real phase: 0

    onInkChanged: requestPaint()
    onColumnsChanged: requestPaint()
    onRowsChanged: requestPaint()

    HoverHandler {
        id: pointer
        enabled: root.reacts && !Settings.still
        onPointChanged: root.requestPaint()
        onHoveredChanged: root.requestPaint()
    }

    FrameAnimation {
        running: root.drift && root.visible && !Settings.still
        onTriggered: {
            root.phase += frameTime * 0.25
            root.requestPaint()
        }
    }

    onPaint: {
        const context = getContext("2d")
        context.reset()
        context.font = `${Math.max(1, Math.round(13 * Settings.textFactor * zoom))}px "${Fonts.mono.name}"`
        context.fillStyle = ink
        context.textBaseline = "middle"
        const near = pointer.hovered ? pointer.point.position : null
        for (let y = 0; y < rows; y++) for (let x = 0; x < columns; x++) {
            const dx = (x + 0.5) / columns * 2 - 1
            const dy = (y + 0.5) / rows * 2 - 1
            if (dx * dx + dy * dy < clear * clear) continue
            let height = Math.sin(x * 0.21 + y * 0.35 + phase) + Math.cos(y * 0.62 - x * 0.13 + phase * 0.7)
            if (still) {
                // Denser around one place, and nothing where the clock is
                height += Math.max(0, 1 - Math.hypot(dx - 0.5, dy + 0.25) / 0.75) * 2.2
                height -= Math.max(0, 1 - Math.hypot((dx + 1) / 0.9, (dy - 1) / 0.8)) * 5
            }
            if (near) {
                const away = Math.hypot(x + 0.5 - near.x / cellWidth, (y + 0.5 - near.y / cellHeight) * cellHeight / cellWidth)
                if (away < reach) height += (1 - away / reach) * 2.2
            }
            const sign = height > 1.8 && (near || still) ? "#" : height > 1.1 ? "+" : height > 0.5 ? ":" : height > -0.1 ? "." : ""
            if (sign != "") context.fillText(sign, x * cellWidth, (y + 0.5) * cellHeight)
        }
    }
}
