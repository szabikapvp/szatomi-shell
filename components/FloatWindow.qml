import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.config

// A float over everything: a menu, a dropdown's list, a tooltip. It is a surface of its own, so the panel it comes from
// can't cut it off. `at` is where it goes, in the target's coordinates
PopupWindow {
    id: root

    required property Item target
    property point at: Qt.point(0, 0)
    property bool open: false
    // Menus and lists take the keyboard and close with a click outside, tooltips don't
    property bool grabs: true
    default property alias content: box.data
    property alias box: box

    signal dismissed()

    anchor.item: target
    anchor.rect: Qt.rect(at.x, at.y, 1, 1)
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.Slide
    color: "transparent"
    visible: open

    Rectangle {
        id: box
        anchors.fill: parent
        radius: Settings.radiusFloat
        color: Colors.floating.fill
    }

    Timer { id: back; interval: 50; onTriggered: if (Hyprland.activeToplevel) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${Hyprland.activeToplevel.address}" })`) }

    HyprlandFocusGrab {
        active: root.open && root.grabs
        windows: [root]
        // Hyprland still counts a normal window as focused after a grab, so it would never get the keyboard back by itself
        onActiveChanged: if (!active && root.target.QsWindow.window instanceof FloatingWindow) back.start()
        onCleared: root.dismissed()
    }
}
