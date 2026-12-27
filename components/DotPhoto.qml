import QtQuick

import qs.config
import "../utils/Pixels.js" as Pixels

// A photo in square dots, as a wallpaper. Every square is as large and as gray as the others, so the picture comes from
// where they are: on black where the photo is light, on cream where it is dark
Canvas {
    id: root

    property string source: ""
    property bool waits: false
    property int cell: 16
    property color ink: Colors.borderStrong
    readonly property int gap: Math.max(1, Math.round(cell / 4))
    readonly property int columns: Math.ceil(width / cell)
    readonly property int rows: Math.ceil(height / cell)
    property bool drawn: false
    readonly property bool ready: drawn || photo.status == Image.Error
    // How large it gets when one pixel is one square and it covers everything
    readonly property size covering: photo.status == Image.Ready ? Qt.size(photo.implicitWidth, photo.implicitHeight) : Qt.size(0, 0)
    // The order in which the squares of a 4 × 4 patch go on as it gets denser
    readonly property var order: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    onInkChanged: requestPaint()
    onColumnsChanged: requestPaint()
    onRowsChanged: requestPaint()
    onAvailableChanged: Qt.callLater(load)
    onCoveringChanged: Qt.callLater(load)
    onImageLoaded: requestPaint()
    // The canvas only draws what it has loaded itself
    function load() {
        if (!available || covering.width < 1 || covering.height < 1) return
        unloadImage(source)
        loadImage(source, covering)
        requestPaint()
    }

    Image {
        id: photo
        visible: false
        source: root.source
        sourceSize: Qt.size(root.columns, root.rows)
        fillMode: Image.PreserveAspectCrop
        asynchronous: root.waits
        cache: false
    }

    onPaint: {
        const context = getContext("2d")
        context.reset()
        if (!isImageLoaded(source) || columns < 1 || rows < 1) return
        const real = Pixels.perUnit(context, Math.min(columns, rows))
        context.save()
        context.scale(1 / real, 1 / real)
        context.drawImage(source, Math.round((columns - covering.width) / 2), Math.round((rows - covering.height) / 2), covering.width, covering.height)
        context.restore()
        const data = context.getImageData(0, 0, columns, rows).data
        context.clearRect(0, 0, width, height)
        const light = []
        for (let i = 0; i < columns * rows; i++) light.push((data[i * 4] * 0.299 + data[i * 4 + 1] * 0.587 + data[i * 4 + 2] * 0.114) / 255)
        // Pale and dark photos use the whole range too
        const sorted = light.slice().sort((a, b) => a - b)
        const low = sorted[Math.floor(sorted.length * 0.03)], high = Math.max(low + 0.05, sorted[Math.floor(sorted.length * 0.97)])
        context.fillStyle = ink
        for (let y = 0; y < rows; y++) for (let x = 0; x < columns; x++) {
            const at = Math.max(0, Math.min(1, (light[y * columns + x] - low) / (high - low)))
            let dense = Settings.dark ? at : 1 - at
            // Nothing where the clock of the lock screen is
            dense -= Math.max(0, 1 - Math.hypot((x + 0.5) / columns / 0.45, (1 - (y + 0.5) / rows) / 0.4)) * 3
            if (dense > (order[y % 4 * 4 + x % 4] + 0.5) / 16) context.fillRect(x * cell, y * cell, cell - gap, cell - gap)
        }
        drawn = true
    }
}
