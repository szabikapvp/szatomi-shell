import Quickshell
import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.old.config
import qs.services
import qs.old.utils

// Outlines the window the close shortcut was pressed on, until a second press closes it or the warning runs out.
// On the overlay layer, so it shows over fullscreen windows too
PanelWindow {
    id: root

    property var modelData
    screen: modelData

    // The window's place in Hyprland's layout, when it's on this screen
    readonly property var window: CloseConfirm.target?.monitor == Hyprland.monitorFor(modelData)?.id ? CloseConfirm.target : null
    readonly property bool shown: CloseConfirm.warning && window !== null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Clicks go through to whatever is below
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: shown || outline.opacity > 0

    Rectangle {
        id: outline

        // Hyprland's layout spans every screen, this one starts at its corner
        x: root.window ? root.window.at[0] - root.modelData.x : 0
        y: root.window ? root.window.at[1] - root.modelData.y : 0
        width: root.window?.size[0] ?? 0
        height: root.window?.size[1] ?? 0
        // Fullscreen windows lose their rounded corners
        radius: root.window && (root.window.fullscreen & 2) ? 0 : Settings.windowRounding
        color: "transparent"
        border.width: Settings.closeOutlineWidth
        border.color: Colors.danger

        opacity: root.shown ? 1 : 0
        Behavior on opacity { Fade {} }
    }
}
