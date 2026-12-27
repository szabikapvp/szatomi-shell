import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Group {
        title: "Wallpaper"
        SetRow { label: "Choose a wallpaper"; detail: "It changes on the screen while you choose."; Button { kind: "main"; text: "Choose"; onClicked: { Wallpaper.target = ""; Shortcuts.triggered("wallpaper") } } }
        Repeater {
            model: Displays.current.length > 1 ? Displays.current.filter(config => !config.disabled) : []
            SetRow {
                required property var modelData
                line: true
                label: modelData.label
                detail: Settings.wallpapers[modelData.key] ? "Has its own" : ""
                changed: Settings.wallpapers[modelData.key] !== undefined
                normal: "the one of all displays"
                onReset: { const own = Object.assign({}, Settings.wallpapers); delete own[modelData.key]; Settings.set("wallpapers", own) }
                Button { text: "Choose"; onClicked: { Wallpaper.target = modelData.key; Shortcuts.triggered("wallpaper") } }
            }
        }
    }
    Group {
        title: "Widgets"
        SetRow { label: "Widgets on the wallpaper"; detail: "The same boxes as in the control center. Windows cover them."; Button { text: "Arrange"; onClicked: Wallpaper.arrange() } }
    }
    Groups { page: "wallpaper" }
}
