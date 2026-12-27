pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The wallpaper of every display, or of single ones, and the widgets on it
Singleton {
    id: root

    readonly property string folder: Settings.wallpaperFolder
    // For every display: a file, "photo:" and a file for one in square dots, or the name of a wallpaper the shell draws itself
    readonly property string all: Settings.wallpaper
    // The main display's
    readonly property string current: of(Displays.current.find(config => config.name == Displays.mainScreen?.name)?.key ?? "")

    // Key of the display the selector sets the wallpaper for, empty for all of them
    property string target: ""
    // Where the new one was clicked, so its squares start there
    property string display: ""
    property point from
    readonly property string selected: of(target)

    // While one is chosen or the widgets are arranged, the wallpaper is in front of the windows
    property bool choosing: false
    property bool arranging: false
    readonly property bool front: choosing || arranging
    function choose() { arranging = false; read(); choosing = true }
    function arrange() { choosing = false; arranging = true }

    // { value, text }: the drawn ones first, then the pictures of the folder. Which icon the square dots have isn't in it,
    // so another icon doesn't make a new list
    property var pictures: []
    readonly property var choices: [
        { value: "ascii", text: "Characters" },
        { value: "dots", text: "Square dots" },
        { value: "logo", text: "Logo" },
        { value: "plain", text: "Plain" }
    ].concat(pictures)
    function meant(value) { return value == "dots" ? "dots:" + sign : value }
    // The icon that is drawn in square dots
    readonly property string sign: selected.startsWith("dots:") ? selected.slice(5) : lastSign
    property string lastSign: "leaf-one"
    onSelectedChanged: if (selected.startsWith("dots:")) lastSign = selected.slice(5)
    readonly property var signs: ["leaf-one", "weather-moon", "weather-sunny", "cloud", "tree-evergreen", "animal-cat", "animal-dog", "music-note-2", "guitar", "games", "rocket", "airplane", "globe", "heart", "star", "drink-coffee"]

    // Whether the chosen picture of the folder is drawn in square dots
    readonly property bool dotted: selected.startsWith("photo:")
    readonly property string file: path(selected)
    readonly property bool photo: file != ""
    // The file of a wallpaper, empty for the ones the shell draws itself
    function path(value) { return value.includes("/") ? value.slice(value.indexOf("/")) : "" }

    function read() { search.running = true }
    Process {
        id: search
        command: ["find", "-L", root.folder, "-maxdepth", "2", "-type", "f", "-regextype", "posix-extended", "-iregex", ".*\\.(png|jpe?g|webp|avif|jxl|bmp)"]
        stdout: StdioCollector {
            onStreamFinished: root.pictures = text.split("\n").filter(line => line != "").sort((a, b) => a.localeCompare(b))
                .map(file => ({ value: file, text: file.split("/").pop().replace(/\.[^.]+$/, "") }))
        }
    }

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

    // Everything as it was before choosing
    function putBack(before) {
        Settings.set("wallpaper", before.all)
        Settings.set("wallpapers", before.single)
    }
}
