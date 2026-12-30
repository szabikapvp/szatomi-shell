import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import qs.components
import qs.config

// A panel that grows out of the pointer, for what goes into the window you're in. Wayland tells nobody else where the
// text cursor is, so the pointer is the closest place. A click beside it closes it
PanelWindow {
    id: root

    property int wide: Settings.wide(360)
    // How high its content would like to be, with the space around it
    property int high: 0
    property int highest: Settings.px(440)
    property point pointer
    property bool placed: false
    property bool open: false
    // Without the keyboard for a moment, so the window behind it gets a key
    property bool lends: false
    readonly property int away: Settings.space3
    default property alias inside: grow.content

    signal finished()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (open || !placed) && !lends ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function leave() { open = false }

    Process {
        running: true
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let at = { x: root.width / 2, y: root.height / 2 }
                try { const read = JSON.parse(text); at = { x: read.x - root.screen.x, y: read.y - root.screen.y } } catch (error) {}
                root.pointer = Qt.point(at.x, at.y)
                root.placed = true
                root.open = true
            }
        }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.leave() }

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        ring: Settings.ring
        from: Qt.rect(root.pointer.x, root.pointer.y, 1, 1)
        onShowingChanged: if (!showing && root.placed && !root.open) root.finished()

        // Below the pointer, above it when there's more room
        goal: {
            const wide = Math.min(root.wide, root.width - root.away * 2), high = Math.min(root.high, root.highest, root.height - root.away * 2)
            const below = root.pointer.y + Settings.space3
            const x = Math.max(root.away, Math.min(root.width - wide - root.away, root.pointer.x))
            const y = below + high <= root.height - root.away ? below : Math.max(root.away, Math.min(root.pointer.y - Settings.space3, root.height - root.away) - high)
            return Qt.rect(Math.round(x), Math.round(y), wide, high)
        }
    }
}
