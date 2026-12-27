pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.config

// Tells Hyprland and the apps about the settings that aren't only the shell's: darker windows, the ring of floating
// ones, the pointer, and light or dark. A config reload drops all of it, so it's sent again after every one
Singleton {
    id: root

    readonly property string pointer: Settings.dark ? "macOS-White" : "macOS"
    // Darker in dark mode, because 22% can't be seen on a dark window
    readonly property real dimming: Settings.dark ? 0.4 : 0.22
    readonly property string ring: "rgb(" + Colors.bg.toString().slice(-6) + ")"
    readonly property string rules: `hl.config({
        general = { col = { active_border = "${ring}", inactive_border = "${ring}" } },
        decoration = { dim_inactive = ${Settings.dimWindows}, dim_strength = ${dimming} },
        input = {
            sensitivity = ${Settings.pointerSpeed / 10},
            accel_profile = "${Settings.pointerAcceleration ? "adaptive" : "flat"}",${layout}
            touchpad = { natural_scroll = ${Settings.naturalScroll}, ["tap-to-click"] = ${Settings.tapToClick} }
        }
    })`
    // Without a language here, Hyprland's config or the installer's decides
    readonly property string layout: /^[a-z]{2,}([,a-z]*)$/.test(Settings.keyboardLayout.replace(/\s/g, "")) ? ` kb_layout = "${Settings.keyboardLayout.replace(/\s/g, "")}",` : ""

    onRulesChanged: Qt.callLater(apply)
    onPointerChanged: Qt.callLater(point)
    Component.onCompleted: { apply(); point(); follow() }

    function apply() {
        Quickshell.execDetached(["hyprctl", "eval", rules])
    }

    // Leaves the pointer alone while ours isn't installed, or programs would fall back to an ugly one
    function point() {
        Quickshell.execDetached(["sh", "-c", `
            for folder in "$HOME/.icons" "$HOME/.local/share/icons" /usr/share/icons; do
                [ -d "$folder/$1/cursors" ] || continue
                hyprctl setcursor "$1" "$2"
                gsettings set org.gnome.desktop.interface cursor-theme "$1"
                gsettings set org.gnome.desktop.interface cursor-size "$2"
                break
            done`, "sh", pointer, String(Settings.pointerSize)])
    }

    // GTK, Qt and browsers read this one key
    function follow() {
        if (Settings.themeApps)
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", Settings.dark ? "prefer-dark" : "prefer-light"])
    }

    Connections {
        target: Settings
        function onDarkChanged() { root.follow() }
        function onThemeAppsChanged() { root.follow() }
        function onPointerSizeChanged() { root.point() }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name == "configreloaded") root.apply() }
    }
}
