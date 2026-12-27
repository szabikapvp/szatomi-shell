import QtQuick
import QtQuick.Templates as T

import qs.config

// The normal slider: thin ticks and a red pointer. The value is written next to it by whoever uses it. Scrolling changes
// it by 5%, the arrows by one step, Page Up and Down by ten, a double click sets it back to `normal`
T.Control {
    id: root

    property real from: 0
    property real to: 100
    property real step: 1
    property real value: 0
    property var normal: undefined
    property var tone: Colors.plain
    readonly property real radius: Settings.radiusMd
    readonly property real part: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property int pitch: Settings.dot(6)
    // Whole spaces between ticks, so the last tick is where the value ends
    readonly property int spaces: Math.max(1, Math.floor((width - Settings.dot(2)) / pitch))
    readonly property int length: spaces * pitch

    signal moved(real value)

    focusPolicy: Qt.StrongFocus
    implicitWidth: Settings.px(240)
    implicitHeight: Settings.control
    Accessible.role: Accessible.Slider

    function put(next) {
        const rounded = from + Math.round((next - from) / step) * step
        const safe = Math.max(from, Math.min(to, rounded))
        if (safe != value) moved(safe)
    }

    Keys.onPressed: event => {
        const by = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_PageUp]: 10, [Qt.Key_PageDown]: -10 }[event.key]
        if (by) put(value + by * step)
        else if (event.key == Qt.Key_Home) put(from)
        else if (event.key == Qt.Key_End) put(to)
        else return
        event.accepted = true
    }

    contentItem: Item {
        Repeater {
            model: root.spaces + 1
            Rectangle {
                required property int index
                x: index * root.pitch
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Settings.px(6)
                width: Settings.hairline
                height: Settings.px(index % 10 == 0 ? 18 : index % 5 == 0 ? 12 : 8)
                color: x <= root.part * root.length ? root.tone.text : root.tone.faint
            }
        }

        Rectangle {
            x: Math.round(root.part * root.length)
            width: Settings.dot(2)
            height: parent.height
            color: Colors.accent
        }
    }

    Dragging { active: area.pressed }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        property real rolled: 0

        function follow(x) { root.put(root.from + x / root.length * (root.to - root.from)) }
        onPressed: mouse => { root.forceActiveFocus(Qt.MouseFocusReason); follow(mouse.x) }
        onPositionChanged: mouse => follow(mouse.x)
        onDoubleClicked: if (root.normal !== undefined) root.put(root.normal)
        // A wheel sends 120 for each notch, a touchpad many small parts of it
        onWheel: wheel => {
            rolled += wheel.angleDelta.y
            const notches = Math.trunc(rolled / 120)
            rolled -= notches * 120
            if (notches) root.put(root.value + notches * Math.max(root.step, (root.to - root.from) * 0.05))
        }
    }

    FocusRing { targetRadius: root.radius }
}
