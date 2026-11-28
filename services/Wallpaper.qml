pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The wallpaper of every display, or of single ones, and the pywal palette that follows the main display's
// while autoColors is on
Singleton {
    id: root

    // The folder setting with ~ expanded
    readonly property string folder: Settings.wallpaperFolder.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    // For every display: picked in the selector, otherwise whatever pywal last set
    readonly property string all: Settings.wallpaper || (Colors.pywal?.wallpaper ?? "")
    // The main display's, which the colors come from
    readonly property string current: of(Displays.current.find(config => config.name == Displays.mainScreen?.name)?.key ?? "")
    readonly property bool generating: wal.running

    // Key of the display the selector sets the wallpaper for, empty for all of them
    property string target: ""
    readonly property string selected: of(target)

    // The wallpaper wal last started on, to catch up when the wallpaper changes mid run
    property string generatedFor: ""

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

    // Follows the main display's wallpaper, however it changed, unless pywal already has its palette
    onCurrentChanged: if (Settings.autoColors && Colors.pywal?.wallpaper != current) generate()

    function generate() {
        if (wal.running || current == "") return
        generatedFor = current
        // -n leaves the wallpaper to the shell, -s the terminals, which get the shell's palette below
        wal.exec(["wal", "-i", current, "-n", "-s", "-q"])
    }

    Process {
        id: wal

        onExited: if (Settings.autoColors && root.generatedFor != root.current) root.generate()
    }

    // hyprlock can't read the shell's palette, so it gets a copy of the one in use, generated or custom
    readonly property string lockTheme: [
        `$wallpaper = ${current}`,
        `$background = ${hyprColor(Colors.background)}`,
        `$text = ${hyprColor(Colors.text)}`
    ].join("\n") + "\n"

    function hyprColor(color) {
        return "rgb(" + color.toString().slice(-6) + ")"
    }

    onLockThemeChanged: lockThemeFile.setText(lockTheme)
    Component.onCompleted: {
        lockThemeFile.setText(lockTheme)
        writeKittyTheme()
    }

    FileView {
        id: lockThemeFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/hyprlock.conf"
    }

    // kitty gets one too, included by its kitty.conf
    readonly property string kittyTheme: [
        ["foreground", Colors.text],
        ["background", Colors.background],
        ["selection_foreground", Colors.background],
        ["selection_background", Colors.text],
        ["cursor", Colors.primary],
        ["cursor_text_color", Colors.background],
        ["url_color", Colors.terminal[1]],
        ["active_border_color", Colors.primary],
        ["inactive_border_color", Colors.mix(Colors.background, Colors.text, 0.15)],
        ["bell_border_color", Colors.primary],
        ["visual_bell_color", Colors.mix(Colors.background, Colors.primary, 0.1)],
        ["wayland_titlebar_color", Colors.background],
        ["tab_bar_background", Colors.background],
        ["tab_bar_margin_color", Colors.background],
        ["active_tab_foreground", Colors.background],
        ["active_tab_background", Colors.text],
        ["inactive_tab_foreground", Colors.terminal[8]],
        ["inactive_tab_background", Colors.background],
        ["mark1_foreground", Colors.background],
        ["mark1_background", Colors.primary],
        ["mark2_foreground", Colors.background],
        ["mark2_background", Colors.text],
        ["mark3_foreground", Colors.text],
        ["mark3_background", Colors.mix(Colors.background, Colors.text, 0.3)],
        ...Colors.terminal.map((color, i) => ["color" + i, color])
    ].map(([key, color]) => key + " #" + color.toString().slice(-6)).join("\n") + "\n"

    // Several colors change together when the palette switches, so they're written once
    onKittyThemeChanged: Qt.callLater(writeKittyTheme)

    function writeKittyTheme() {
        kittyThemeFile.setText(kittyTheme)
    }

    FileView {
        id: kittyThemeFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/kitty.conf"

        // kitty reloads its config on SIGUSR1, so open terminals switch too
        onSaved: kittyReload.exec(["pkill", "-USR1", "-x", "kitty"])
    }

    Process {
        id: kittyReload
    }

    // Turning it on generates a palette for the current wallpaper, unless pywal already has one
    Connections {
        target: Settings

        function onAutoColorsChanged() {
            if (Settings.autoColors && Colors.pywal?.wallpaper != root.current) root.generate()
        }
    }
}
