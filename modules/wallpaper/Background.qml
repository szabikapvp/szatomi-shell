import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils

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
    WlrLayershell.layer: WlrLayer.Background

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
}
