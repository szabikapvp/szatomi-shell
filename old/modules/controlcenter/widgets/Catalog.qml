import QtQuick

import qs.old.config

// Every widget the control center can show. To add one, make a tile in this folder and list it here.
// Sizes are [columns, rows]; when a widget is added, the first size that fits is used
QtObject {
    readonly property var buttonSizes: range(1, Settings.controlCenterColumns).map(w => [w, 1])
    readonly property var sliderSizes: range(2, Settings.controlCenterMaxRows).map(h => [1, h]).concat(buttonSizes)
    readonly property var panelSizes: [[2, 2], [2, 3], [3, 2], [4, 2], [2, 4]]
    // Wide enough for its placeholder first, a lone icon only when nothing else fits
    readonly property var searchSizes: buttonSizes.slice(1).concat(buttonSizes.slice(0, 1))
    // A cover with room for a title beside it, never a lone icon
    readonly property var musicSizes: [[2, 2], [4, 2], [3, 2], [2, 3]].concat(buttonSizes.slice(1).reverse())

    readonly property var entries: [
        { type: "wifi", name: "Wi-Fi", icon: "wifi-4", tile: Qt.resolvedUrl("WifiTile.qml"), page: Qt.resolvedUrl("../WifiPage.qml"), sizes: buttonSizes },
        { type: "bluetooth", name: "Bluetooth", icon: "bluetooth", tile: Qt.resolvedUrl("BluetoothTile.qml"), page: Qt.resolvedUrl("../BluetoothPage.qml"), sizes: buttonSizes },
        { type: "settings", name: "Settings", icon: "settings", tile: Qt.resolvedUrl("SettingsTile.qml"), page: Qt.resolvedUrl("../SettingsPage.qml"), sizes: buttonSizes },
        { type: "power", name: "Power", icon: "power", tile: Qt.resolvedUrl("PowerTile.qml"), page: Qt.resolvedUrl("../PowerPage.qml"), sizes: buttonSizes },
        { type: "autoclicker", name: "Autoclicker", icon: "autoclicker", tile: Qt.resolvedUrl("AutoClickerTile.qml"), page: Qt.resolvedUrl("../AutoClickerPage.qml"), sizes: buttonSizes },
        { type: "music", name: "Music", icon: "music", tile: Qt.resolvedUrl("MusicTile.qml"), page: Qt.resolvedUrl("../MusicPage.qml"), sizes: musicSizes },
        { type: "search", name: "Search", icon: "search", tile: Qt.resolvedUrl("SearchTile.qml"), page: Qt.resolvedUrl("../LauncherPage.qml"), sizes: searchSizes },
        { type: "volume", name: "Volume", icon: "volume-2", tile: Qt.resolvedUrl("VolumeTile.qml"), page: Qt.resolvedUrl("../SettingsPage.qml"), pageProperties: { category: "Audio" }, sizes: sliderSizes },
        { type: "brightness", name: "Brightness", icon: "brightness-3", tile: Qt.resolvedUrl("BrightnessTile.qml"), sizes: sliderSizes },
        { type: "cpu", name: "CPU", icon: "cpu", tile: Qt.resolvedUrl("CpuTile.qml"), sizes: panelSizes },
        { type: "ram", name: "RAM", icon: "ram", tile: Qt.resolvedUrl("RamTile.qml"), sizes: panelSizes },
        { type: "gpu", name: "GPU", icon: "gpu", tile: Qt.resolvedUrl("GpuTile.qml"), sizes: panelSizes },
        { type: "clock", name: "Clock", icon: "clock", tile: Qt.resolvedUrl("ClockTile.qml"), sizes: panelSizes },
        { type: "calendar", name: "Calendar", icon: "calendar", tile: Qt.resolvedUrl("CalendarTile.qml"), sizes: panelSizes }
    ]

    // Used until the layout is first edited
    readonly property var defaultLayout: [
        { type: "wifi", x: 0, y: 0, w: 2, h: 1 },
        { type: "bluetooth", x: 2, y: 0, w: 2, h: 1 },
        { type: "clock", x: 0, y: 1, w: 2, h: 2 },
        { type: "volume", x: 2, y: 1, w: 1, h: 3 },
        { type: "brightness", x: 3, y: 1, w: 1, h: 3 },
        { type: "power", x: 0, y: 3, w: 2, h: 1 },
        { type: "search", x: 0, y: 4, w: 4, h: 1 }
    ]

    function find(type) {
        return entries.find(entry => entry.type === type) ?? null
    }

    function range(from, to) {
        return Array.from({ length: Math.max(0, to - from + 1) }, (_, i) => from + i)
    }
}
