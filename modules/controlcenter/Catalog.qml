import QtQuick

import qs.config
import qs.services
import "boxes"

// Every box the board can have. To add one, make it in boxes/ and list it here. `sizes` are in cells, the first is what
// it gets when it's put on the board. What this computer doesn't have isn't there
QtObject {
    property int columns: Settings.controlCenterColumns
    // The most rows the board can have
    property int rows: 12
    readonly property int full: Math.min(4, columns)
    readonly property var switchSizes: [[1, 1], [2, 1]]
    readonly property var pageSizes: [[2, 1], [1, 1], [2, 2]]
    readonly property var fillSizes: [[1, 2], [2, 1], [full, 1]]
    readonly property var valueSizes: [[2, 2], [2, 1], [1, 1]]

    readonly property var all: [
        { type: "clock", name: "Clock", glyph: "clock", sizes: [[2, 2], [2, 1]] },
        { type: "wifi", name: "Wi-Fi", glyph: "wifi-1", sizes: pageSizes, there: Network.hasWifi },
        { type: "bluetooth", name: "Bluetooth", glyph: "bluetooth", sizes: pageSizes, there: Bluetooth.available },
        { type: "disturb", name: "Do not disturb", glyph: "weather-moon", sizes: switchSizes },
        { type: "dark", name: "Light and dark", glyph: "dark-theme", sizes: switchSizes },
        { type: "volume", name: "Volume", glyph: "speaker-2", sizes: fillSizes },
        { type: "brightness", name: "Brightness", glyph: "weather-sunny", sizes: fillSizes, there: Brightness.available },
        { type: "microphone", name: "Microphone", glyph: "mic", sizes: fillSizes },
        { type: "processor", name: "Processor", glyph: "developer-board", sizes: valueSizes },
        { type: "memory", name: "Memory", glyph: "ram", sizes: valueSizes },
        { type: "graphics", name: "Graphics", glyph: "cube", sizes: valueSizes, there: Gpu.supported },
        { type: "load", name: "Everything in one", glyph: "data-usage", sizes: [[full, 2], [full, 1]] },
        { type: "heat", name: "Temperatures", glyph: "temperature", sizes: [[2, 1], [2, 2]] },
        { type: "disk", name: "Disk", glyph: "hard-drive", sizes: valueSizes },
        { type: "battery", name: "Battery", glyph: "battery-5", sizes: valueSizes, there: Battery.available },
        { type: "music", name: "Music", glyph: "music-note-2", sizes: [[full, 2], [full, 1], [2, 1], [2, 2]] },
        { type: "dots", name: "Visualizer", glyph: "data-histogram", sizes: [[2, 1], [1, 1], [2, 2]] },
        { type: "calendar", name: "Calendar", glyph: "calendar", sizes: [[2, 2], [2, 1], [full, 2]] },
        { type: "timer", name: "Timer", glyph: "timer", sizes: [[2, 2], [2, 1]] },
        { type: "notes", name: "Notes", glyph: "note", sizes: [[2, 1], [2, 2], [full, 1], [full, 2]] },
        { type: "servers", name: "Your servers", glyph: "server", sizes: [[2, 1], [2, 2]], there: Settings.servers.length > 0 },
        { type: "record", name: "Record the screen", glyph: "record", sizes: switchSizes },
        { type: "clicker", name: "Autoclicker", glyph: "cursor-click", sizes: switchSizes },
        { type: "screenshot", name: "Screenshot", glyph: "screenshot", sizes: switchSizes },
        { type: "settings", name: "Settings", glyph: "settings", sizes: switchSizes },
        { type: "power", name: "Power", glyph: "power", sizes: switchSizes }
    ]
    // A box one cell high can be as wide as the board, and one that is one cell wide as high
    function longer(sizes) {
        const has = (w, h) => sizes.some(size => size[0] == w && size[1] == h), more = []
        if (has(2, 1)) for (let w = 3; w <= columns; w++) more.push([w, 1])
        if (has(1, 2)) for (let h = 3; h <= rows; h++) more.push([1, h])
        return sizes.concat(more)
    }
    // Same sizes twice when the board is narrow, wider ones than the board never
    readonly property var entries: all.filter(entry => entry.there !== false).map(entry => Object.assign({}, entry, {
        sizes: longer(entry.sizes).filter((size, i, sizes) => size[0] <= columns && sizes.findIndex(other => other[0] == size[0] && other[1] == size[1]) == i),
        file: Qt.resolvedUrl("boxes/" + entry.type[0].toUpperCase() + entry.type.slice(1) + "Box.qml")
    }))

    // The board of a new user, with four columns as the guidebook draws it
    readonly property string second: Brightness.available ? "brightness" : "microphone"
    // What this computer lacks leaves no hole: something of the same size has its place
    readonly property var stock: {
        const used = drawn.map(box => box.type)
        return drawn.map(box => {
            if (find(box.type)) return box
            const other = ["timer", "notes", "heat", "dark", "record", "memory", "disk"].find(type => !used.includes(type) && find(type).sizes.some(size => size[0] == box.w && size[1] == box.h))
            if (other) used.push(other)
            return other ? Object.assign({}, box, { type: other }) : box
        })
    }
    readonly property bool wide: columns == 5
    readonly property var drawn: columns == 3 ? [
        { type: "clock", x: 0, y: 0, w: 2, h: 2 },
        { type: "wifi", x: 2, y: 0, w: 1, h: 1 },
        { type: "bluetooth", x: 2, y: 1, w: 1, h: 1 },
        { type: "volume", x: 0, y: 2, w: 1, h: 2 },
        { type: second, x: 1, y: 2, w: 1, h: 2 },
        { type: "disturb", x: 2, y: 2, w: 1, h: 1 },
        { type: "dark", x: 2, y: 3, w: 1, h: 1 },
        { type: "processor", x: 0, y: 4, w: 2, h: 2 },
        { type: "settings", x: 2, y: 4, w: 1, h: 1 },
        { type: "power", x: 2, y: 5, w: 1, h: 1 },
        { type: "music", x: 0, y: 6, w: 3, h: 2 },
        { type: "screenshot", x: 0, y: 8, w: 1, h: 1 },
        { type: "record", x: 1, y: 8, w: 1, h: 1 },
        { type: "clicker", x: 2, y: 8, w: 1, h: 1 }
    ] : [
        { type: "clock", x: 0, y: 0, w: 2, h: 2 },
        { type: "wifi", x: 2, y: 0, w: 2, h: 1 },
        { type: "bluetooth", x: 2, y: 1, w: wide && !Bluetooth.available ? 2 : 1, h: 1 },
        { type: "disturb", x: wide && !Bluetooth.available ? 4 : 3, y: 1, w: wide && Bluetooth.available ? 2 : 1, h: 1 },
        { type: "volume", x: 0, y: 2, w: 1, h: 2 },
        { type: second, x: 1, y: 2, w: 1, h: 2 },
        { type: "processor", x: 2, y: 2, w: 2, h: 2 },
        { type: "music", x: 0, y: 4, w: 4, h: 2 },
        { type: "settings", x: 0, y: 6, w: 1, h: 1 },
        { type: "screenshot", x: 1, y: 6, w: 1, h: 1 },
        { type: "clicker", x: 2, y: 6, w: 1, h: 1 },
        { type: "power", x: 3, y: 6, w: 1, h: 1 }
    ].concat(wide ? [
        { type: "dark", x: 4, y: 0, w: 1, h: 1 },
        { type: "memory", x: 4, y: 2, w: 1, h: 1 },
        { type: "disk", x: 4, y: 3, w: 1, h: 1 },
        { type: "graphics", x: 4, y: 4, w: 1, h: 1 },
        { type: "dots", x: 4, y: 5, w: 1, h: 1 },
        { type: "record", x: 4, y: 6, w: 1, h: 1 }
    ] : [])

    function find(type) { return entries.find(entry => entry.type == type) ?? null }
}
