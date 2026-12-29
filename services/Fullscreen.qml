pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {

    // Falls back to the focused monitor for windows without an explicit screen
    function active(screen) {
        let monitor = screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
        const workspace = monitor?.activeWorkspace
        // Hyprland also says this of a maximized window, which leaves the bar free
        return (workspace?.hasFullscreen ?? false) && workspace.toplevels.values.some(window => window.wayland?.fullscreen ?? false)
    }

    // Whether something lies over the bar: a fullscreen window, or the wallpaper while it's chosen
    function coversBar(screen) { return Wallpaper.front || active(screen) }

    // The bar is covered in fullscreen, so its reserved space would leave a gap
    function exclusionMode(screen) {
        return active(screen) ? ExclusionMode.Ignore : ExclusionMode.Normal
    }
}
