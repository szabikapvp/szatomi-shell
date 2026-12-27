import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils
import "../controlcenter"

// The wallpaper of one display. A new one comes over the last in squares, from where it was chosen
PanelWindow {
    id: root

    required property var modelData
    readonly property string wanted: Wallpaper.forScreen(modelData.name)
    readonly property bool ready: front.loaded

    screen: modelData
    color: Colors.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: Wallpaper.front ? WlrLayer.Top : WlrLayer.Background
    WlrLayershell.keyboardFocus: arranges ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The widgets are on the main display. Windows beside each other cover them completely, so then they rest
    readonly property bool main: modelData.name == Displays.mainScreen?.name
    readonly property bool arranges: main && Wallpaper.arranging
    readonly property int workspace: Hyprland.monitors.values.find(one => one.name == modelData.name)?.activeWorkspace?.id ?? 0
    readonly property bool covered: Spaces.windowsOf(workspace).some(place => !place.floating)
    readonly property int away: Settings.space3
    readonly property int barred: Settings.barGap + Settings.bar

    // Two pictures that take turns: the new one comes over the other, which stays below until it's covered. So nothing is
    // ever read again while it can be seen
    component Side: Squares {
        id: side
        property string file: ""
        property bool due: false
        readonly property bool loaded: picture.item?.ready ?? false
        anchors.fill: parent
        shown: false
        z: root.front == side ? 1 : 0
        from: Wallpaper.display == root.modelData.name ? Wallpaper.from : Qt.point(width / 2, height / 2)
        onLoadedChanged: root.start()
        onSettled: if (shown && root.front == side) root.behind.clear()
        function clear() { put(false); file = "" }
        Loader { id: picture; anchors.fill: parent; active: side.file != ""; sourceComponent: WallpaperPicture { file: side.file; waits: true } }
    }
    Item {
        anchors.fill: parent
        Side { id: one }
        Side { id: two }
    }
    property Side front: one
    readonly property Side behind: front == one ? two : one

    Component.onCompleted: { one.file = wanted; one.put(true) }
    onWantedChanged: if (one.file != "" || two.file != "") show(wanted)
    function show(what) {
        // One that is still being read is simply another one now
        if (front.due) { front.file = what; start(); return }
        front.put(true)
        front = behind
        front.put(false)
        front.file = what
        front.due = true
        start()
    }
    // Waits until the new picture is read
    function start() { if (front.due && front.loaded) { front.due = false; front.shown = true } }

    Loader {
        active: root.main && (root.arranges || Settings.wallpaperWidgets.length > 0)
        visible: root.arranges || !root.covered && !Wallpaper.choosing
        // As many cells as fit in what the bar leaves. What is left over is shared by the gaps, and the edge is as wide as
        // they are on average, so it's the same on all four sides
        readonly property int pitch: Settings.cell + Settings.space3
        readonly property int free: root.height - root.barred
        readonly property int across: Math.max(2, Math.floor((root.width - root.away * 2 + Settings.space3) / pitch))
        readonly property int down: Math.max(2, Math.floor((free - root.away * 2 + Settings.space3) / pitch))
        readonly property real sideways: (root.width - across * Settings.cell) / (across - 1)
        readonly property real upright: (free - down * Settings.cell) / (down - 1)
        readonly property int edge: Math.round((sideways + upright) / 2 / (1 + 1 / (across - 1) + 1 / (down - 1)))
        width: root.width - edge * 2
        height: free - edge * 2
        x: edge
        y: edge + (Settings.barOnTop ? root.barred : 0)

        sourceComponent: FocusScope {
            focus: true
            Keys.onPressed: event => {
                if (event.key == Qt.Key_Escape || event.key == Qt.Key_Return || event.key == Qt.Key_Enter) { if (!root.arranges) return; Wallpaper.arranging = false }
                else if (!board.key(event)) return
                event.accepted = true
            }
            Board {
                id: board
                anchors.fill: parent
                free: true
                columns: parent.parent.across
                most: parent.parent.down
                across: (parent.width - columns * cell) / (columns - 1)
                down: (parent.height - most * cell) / (most - 1)
                saved: Array.from(Settings.wallpaperWidgets)
                arranging: Wallpaper.arranging
                onArrangingChanged: { if (Wallpaper.arranging != arranging) Wallpaper.arranging = arranging; if (arranging) parent.forceActiveFocus() }
                onChanged: layout => Settings.set("wallpaperWidgets", layout)
                onPageRequested: page => Panels.settings(page)
                Connections { target: Wallpaper; function onArrangingChanged() { board.arranging = Wallpaper.arranging } }
            }
        }
    }
}
