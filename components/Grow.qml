import QtQuick

import qs.config
import qs.utils

// The button turns into the panel. It starts with the place, size and corners of `from` and grows to `goal`, both in
// this item's coordinates. What's inside keeps its size and is uncovered. Closing is the same backwards and faster.
// Nothing this large bounces, only what a hand threw. A new goal while it's open slides the same panel over. With less movement it fades in where it is
Item {
    id: root

    property rect from
    property rect goal
    property real fromRadius: Settings.radiusMd
    property real radius: Settings.radiusLg
    property color color: Colors.surface
    // The cream ring that keeps a white panel visible over a window
    property int ring: 0
    property bool open: false
    default property alias content: inside.data
    property alias box: box

    readonly property real progress: part.value
    readonly property bool showing: open || part.value > 0 || opacity > 0 && Settings.fades

    opacity: Settings.fades ? (open ? 1 : 0) : 1
    Behavior on opacity { Fade {} }

    Spring {
        id: part
        // A window that was just made has no size yet, and its places would be wrong
        to: root.open && root.width > 0 && root.height > 0 ? 1 : 0
        kind: root.open ? "panel" : "panelClose"
        epsilon: 0.002
    }

    // While a hand holds it, it follows the hand. Let go, it flies to its goal with the hand's speed
    property bool held: false
    property string landing: ""
    readonly property point at: Qt.point(left.value, up.value)

    function carry(x, y) {
        held = true
        left.stop(); up.stop()
        left.value = x; up.value = y
    }

    function release(speedX, speedY, thrown) {
        held = false
        landing = thrown ? "toss" : "panel"
        left.velocity = thrown ? speedX : 0; up.velocity = thrown ? speedY : 0
        left.animate(); up.animate()
    }

    component Side: Spring {
        kind: root.landing || "panel"
        instant: Settings.still || part.value == 0
        onSettled: if (!root.held && !left.running && !up.running) root.landing = ""
    }
    Side { id: left; to: root.goal.x }
    Side { id: up; to: root.goal.y }
    Side { id: wide; to: root.goal.width }
    Side { id: high; to: root.goal.height }

    function mix(a, b) { return a + (b - a) * part.value }

    Rectangle {
        anchors.fill: box
        anchors.margins: -root.ring * Math.max(0, Math.min(1, part.value))
        visible: root.ring > 0 && box.visible
        radius: box.radius + root.ring
        color: Colors.bg
    }

    Rectangle {
        id: box
        visible: Settings.fades ? root.opacity > 0 : part.value > 0
        x: Settings.fades ? left.value : root.mix(root.from.x, left.value)
        y: Settings.fades ? up.value : root.mix(root.from.y, up.value)
        width: Settings.fades ? wide.value : Math.max(1, root.mix(root.from.width, wide.value))
        height: Settings.fades ? high.value : Math.max(1, root.mix(root.from.height, high.value))
        radius: Settings.fades ? root.radius : Math.max(0, root.mix(root.fromRadius, root.radius))
        color: root.color

        // Cut off at the box. The padding of a panel keeps its content away from the round corners
        Item {
            anchors.fill: parent
            clip: true
            Item {
                id: inside
                x: left.value - box.x
                y: up.value - box.y
                width: root.goal.width
                height: root.goal.height
            }
        }

        // Clicks on the panel stay in it
        MouseArea { anchors.fill: parent; z: -1; acceptedButtons: Qt.AllButtons }
        Dragging { active: root.held }
    }
}
