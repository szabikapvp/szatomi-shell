pragma Singleton

import QtQuick
import Quickshell

import qs.config

// The wallpaper of every display, or of single ones
Singleton {
    id: root

    readonly property string folder: Settings.wallpaperFolder
    // For every display: a file, or the name of a wallpaper the shell draws itself
    readonly property string all: Settings.wallpaper
    // The main display's
    readonly property string current: of(Displays.current.find(config => config.name == Displays.mainScreen?.name)?.key ?? "")

    // Key of the display the selector sets the wallpaper for, empty for all of them
    property string target: ""
    // Where the new one was clicked, so its squares start there
    property string display: ""
    property point from
    readonly property string selected: of(target)

    // The wallpaper of a display by its key, its own if it has one
    function of(key) {
        return (key != "" && Settings.wallpapers[key]) || all
    }

    function forScreen(name) {
        return of(Displays.current.find(config => config.name == name)?.key ?? "")
    }

    // Setting it for all displays drops the ones set for single displays
    function set(path) {
        if (target == "") {
            Settings.set("wallpaper", path)
            Settings.reset("wallpapers")
        } else {
            const wallpapers = Object.assign({}, Settings.wallpapers)
            wallpapers[target] = path
            Settings.set("wallpapers", wallpapers)
        }
    }
}
