import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.config

// A small window of the shell. It floats, see the window rules in hyprland.lua, and closes with its shortcut too
FloatingWindow {
    id: root

    property size room
    signal finished()

    color: Colors.bg
    // Never larger than most of the display
    implicitWidth: Math.min(room.width, Math.round((screen?.width ?? 1920) * 0.9))
    implicitHeight: Math.min(room.height, Math.round((screen?.height ?? 1080) * 0.85))
    onVisibleChanged: if (!visible) finished()

    // Its shortcut brings it to the front, or closes it when it's there already
    function call() {
        if (Hyprland.activeToplevel?.title == title && Hyprland.activeToplevel?.wayland?.appId == "org.quickshell") finished()
        else Hyprland.dispatch(`hl.dsp.focus({ window = "title:^${title}$" })`)
    }
}
