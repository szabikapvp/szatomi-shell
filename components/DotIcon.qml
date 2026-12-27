import QtQuick

import qs.config
import "../utils/Pixels.js" as Pixels

// A filled Fluent icon in square dots on a grid of 18 × 18: 72, 144 or 216 px
Canvas {
    id: root

    property string name: ""
    property int size: 144
    property color ink: Colors.text
    readonly property int grid: 18
    // The size of a cell in real pixels, for wallpapers
    property int fine: 0
    readonly property int cell: fine > 0 ? fine : Settings.dot(size / grid)
    // A quarter of a cell stays empty
    readonly property int gap: Math.max(1, Math.round(cell / 4))
    property var dots: []

    implicitWidth: grid * cell
    implicitHeight: implicitWidth

    onNameChanged: { dots = []; requestPaint() }
    onInkChanged: requestPaint()
    onCellChanged: requestPaint()
    onAvailableChanged: requestPaint()

    onPaint: {
        const context = getContext("2d")
        context.reset()
        if (name == "") return
        if (dots.length == 0) dots = read(context)
        context.clearRect(0, 0, width, height)
        context.fillStyle = ink
        for (const dot of dots) context.fillRect(dot[0] * cell, dot[1] * cell, cell - gap, cell - gap)
    }

    // Draws the icon once and keeps the squares it covers more than half of. On this canvas, since QML has no other
    function read(context) {
        const fine = Math.floor(width / grid)
        const full = fine * grid
        const real = Pixels.perUnit(context, full)
        context.save()
        context.scale(1 / real, 1 / real)
        context.font = `${full}px "${Fonts.iconFilled.name}"`
        context.textAlign = "center"
        context.textBaseline = "alphabetic"
        context.fillStyle = "#000000"
        context.fillText(Fonts.glyph(name), full / 2, full * Fonts.iconAscent)
        context.restore()
        const data = context.getImageData(0, 0, full, full).data
        const found = []
        for (let y = 0; y < grid; y++) for (let x = 0; x < grid; x++) {
            let covered = 0
            for (let j = 0; j < fine; j++) for (let i = 0; i < fine; i++)
                covered += data[((y * fine + j) * full + x * fine + i) * 4 + 3]
            if (covered > fine * fine * 127) found.push([x, y])
        }
        return found
    }
}
