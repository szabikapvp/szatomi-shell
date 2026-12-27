import QtQuick

import qs.config
import qs.utils

// The button turns into the panel. It starts with the place, size and corners of `from`, a rect in this item's parent,
// and grows to its own x, y, width and height. What's inside keeps its size and is uncovered. Closing is the same
// backwards, faster and without a bounce. With less movement it fades in where it belongs
Item {
    id: root

    property rect from
    property real fromRadius: Settings.radiusMd
    property real radius: Settings.radiusLg
    property color color: Colors.surface
    // The cream ring that keeps a white panel visible over a window
    property int ring: 0
    property bool open: false
    // Bounces on the way in, which only large panels do
    property bool bounces: true
    default property alias content: inside.data

    readonly property bool showing: open || part.running || fade.running || opacity > 0 && Settings.fades
    readonly property real progress: part.value
    // The box as it is drawn now
    readonly property alias box: box

    signal closed()

    opacity: Settings.fades ? (open ? 1 : 0) : 1
    Behavior on opacity { Fade { id: fade } }
    onOpacityChanged: if (Settings.fades && opacity == 0 && !open) closed()

    Spring {
        id: part
        to: root.open ? 1 : 0
        kind: root.open ? (root.bounces ? "bounce" : "panel") : "panelClose"
        epsilon: 0.002
        onSettled: if (!root.open && !Settings.fades) root.closed()
    }

    // The next menu of the bar is the same panel, which slides over and changes its size
    Spring { id: wide; to: root.width; kind: "bounce"; instant: Settings.still || part.value == 0 }
    Spring { id: high; to: root.height; kind: "bounce"; instant: Settings.still || part.value == 0 }

    function mix(a, b) { return a + (b - a) * part.value }

    Rectangle {
        anchors.fill: box
        anchors.margins: -root.ring * Math.min(1, part.value)
        visible: root.ring > 0 && box.visible
        radius: box.radius + root.ring
        color: Colors.bg
    }

    Rectangle {
        id: box
        visible: Settings.fades || part.value > 0
        x: root.mix(root.from.x - root.x, root.width - wide.value)
        y: root.mix(root.from.y - root.y, root.height - high.value)
        width: Math.max(1, root.mix(root.from.width, wide.value))
        height: Math.max(1, root.mix(root.from.height, high.value))
        radius: Math.min(Math.max(0, root.mix(root.fromRadius, root.radius)), width / 2, height / 2)
        color: root.color
        clip: true

        Item {
            id: inside
            width: root.width
            height: root.height
        }
    }
}
