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
    property string last: ""
    readonly property bool ready: under.ready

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

    Component.onCompleted: last = wanted
    onWantedChanged: if (last != "") cover.show(wanted)

    WallpaperPicture { id: under; anchors.fill: parent; waits: true; file: root.last || root.wanted }
    Squares {
        id: cover
        anchors.fill: parent
        shown: false
        from: Wallpaper.display == root.modelData.name ? Wallpaper.from : Qt.point(width / 2, height / 2)
        property string file: ""
        // Waits until the new picture is read
        property bool due: false
        function show(what) { if (shown) root.last = file; shown = false; file = what; due = true; start() }
        function start() { if (due && (next.item?.ready ?? false)) { due = false; shown = true } }
        onSettled: if (shown) { root.last = file; Qt.callLater(rest) }
        function rest() { if (!due) { ready = false; shown = false; ready = true; file = "" } }
        Loader { id: next; anchors.fill: parent; active: cover.file != ""; onLoaded: cover.start(); sourceComponent: WallpaperPicture { file: cover.file; waits: true; onReadyChanged: cover.start() } }
    }

    Loader {
        active: root.main && (root.arranges || Settings.wallpaperWidgets.length > 0)
        visible: root.arranges || !root.covered && !Wallpaper.choosing
        // As many cells as fit, in the middle of what the bar leaves
        readonly property int pitch: Settings.cell + Settings.space3
        readonly property int across: Math.floor((root.width - root.away * 2 + Settings.space3) / pitch)
        readonly property int down: Math.floor((root.height - root.barred - root.away * 2 + Settings.space3) / pitch)
        width: across * pitch - Settings.space3
        height: down * pitch - Settings.space3
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - root.barred - height) / 2) + (Settings.barOnTop ? root.barred : 0)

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
                columns: Math.max(4, parent.parent.across)
                most: Math.max(2, parent.parent.down)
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
