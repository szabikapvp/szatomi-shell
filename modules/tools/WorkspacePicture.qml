import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import qs.config
import qs.services

// A small live picture of a workspace, in the shape of its display
ClippingRectangle {
    id: root

    property int workspace: 1
    property bool live: true
    // A window that is being dragged leaves its place empty
    property var without: null
    readonly property var monitor: (Hyprland.workspaces.values.find(one => one.id == workspace)?.monitor ?? Hyprland.focusedMonitor)
    readonly property bool turned: (monitor?.lastIpcObject?.transform ?? 0) % 2 == 1
    readonly property real screenWidth: monitor ? (turned ? monitor.height : monitor.width) / monitor.scale : 1920
    readonly property real screenHeight: monitor ? (turned ? monitor.width : monitor.height) / monitor.scale : 1080
    readonly property real fit: width / screenWidth

    height: Math.round(width * screenHeight / screenWidth)
    radius: Settings.radiusMd
    color: Colors.of(Colors.dark).desktop

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 640
        readonly property string file: Wallpaper.forScreen(root.monitor?.name ?? "")
        source: file.startsWith("/") ? "file://" + file : ""
    }

    Repeater {
        model: Spaces.windowsOf(root.workspace)
        ScreencopyView {
            required property var modelData
            visible: modelData.window != root.without
            x: Math.round(modelData.x * root.fit)
            y: Math.round(modelData.y * root.fit)
            width: Math.round(modelData.w * root.fit)
            height: Math.round(modelData.h * root.fit)
            captureSource: modelData.window.wayland
            live: root.live
        }
    }
}
