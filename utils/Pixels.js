.pragma library

// How many real pixels one unit of a canvas has: 1.5 on a display scaled to 150%. getImageData counts real pixels, and
// neither the canvas nor Screen says the exact number, so a line of a known length is drawn and measured. Clears the canvas
function perUnit(context, size) {
    const long = Math.max(1, Math.floor(size / 4))
    context.clearRect(0, 0, size, size)
    context.fillStyle = "#000000"
    context.fillRect(0, 0, long, 1)
    const data = context.getImageData(0, 0, size, 1).data
    let covered = 0
    for (let i = 3; i < size * 4; i += 4) covered += data[i]
    context.clearRect(0, 0, size, size)
    // Wayland counts scales in parts of 120
    return Math.max(1, Math.round(covered / 255 / long * 120) / 120)
}
