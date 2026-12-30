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

    // Counted from the middle of the target, which stays where it is while it's pressed and a little smaller
    function place() {
        const middle = target.mapToItem(null, target.width / 2, target.height / 2)
        anchor.rect = Qt.rect(Math.round(middle.x - target.width / 2 + at.x), Math.round(middle.y - target.height / 2 + at.y), 1, 1)
    }
    onAtChanged: place()

    anchor.window: target.QsWindow.window
    anchor.onAnchoring: place()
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

    // Focusing a window also moves the pointer to its middle, which nobody asked for here
    Timer {
        id: back
        interval: 50
        onTriggered: if (Hyprland.activeToplevel) Quickshell.execDetached(["hyprctl", "eval", `
            local was = hl.get_config("cursor.no_warps")
            hl.config({ cursor = { no_warps = true } })
            hl.dispatch(hl.dsp.focus({ window = "address:0x${Hyprland.activeToplevel.address}" }))
            hl.config({ cursor = { no_warps = was } })`])
    }

    HyprlandFocusGrab {
        active: root.open && root.grabs
        windows: [root]
        // Hyprland still counts a normal window as focused after a grab, so it would never get the keyboard back by itself
        onActiveChanged: if (!active && root.target.QsWindow.window instanceof FloatingWindow) back.start()
        onCleared: root.dismissed()
    }
}
