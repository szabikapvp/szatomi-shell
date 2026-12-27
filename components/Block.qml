import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

// A slider that fills its place: the whole block, black up to the value. The icon and the words change color exactly
// where the fill passes under them. Lies down or stands
T.Control {
    id: root

    property real value: 0
    property bool standing: false
    property string glyph: ""
    property string words: ""
    // What isn't filled. White on a board, control gray elsewhere
    property color rest: tone.control
    property var tone: Colors.plain
    property real radius: Settings.radiusMd
    property bool usable: true

    signal moved(real value)
    signal doubleClicked()

    focusPolicy: usable ? Qt.StrongFocus : Qt.NoFocus
    implicitWidth: standing ? Settings.cell : Settings.px(200)
    implicitHeight: standing ? Settings.cell * 2 + Settings.space3 : Settings.control
    Accessible.role: Accessible.Slider

    Spring { id: level; to: Math.max(0, Math.min(1, root.value)); epsilon: 0.001; instant: Settings.still || area.pressed }

    function put(next) { moved(Math.max(0, Math.min(1, Math.round(next * 100) / 100))) }

    Keys.onPressed: event => {
        const by = { [Qt.Key_Right]: 1, [Qt.Key_Up]: 1, [Qt.Key_Left]: -1, [Qt.Key_Down]: -1, [Qt.Key_PageUp]: 10, [Qt.Key_PageDown]: -10 }[event.key]
        if (by) put(value + by / 100)
        else if (event.key == Qt.Key_Home) put(0)
        else if (event.key == Qt.Key_End) put(1)
        else return
        event.accepted = true
    }

    component Face: Item {
        id: face
        property color ground
        property color ink
        property bool filled: false
        width: root.width
        height: root.height

        Rectangle { anchors.fill: parent; radius: root.radius; color: face.ground }

        Icon {
            readonly property real edge: root.standing ? (root.width - width) / 2 : (root.height - height) / 2
            x: edge
            y: root.standing ? root.height - height - edge : edge
            size: root.standing ? Settings.iconSizeAlone : Settings.iconSize
            name: root.glyph
            filled: face.filled
            color: face.ink
        }

        StyledText {
            visible: root.words != ""
            x: root.standing ? (root.width - width) / 2 : root.width - width - Settings.padding
            y: root.standing ? Settings.padding : (root.height - height) / 2
            text: root.words
            color: face.ink
        }
    }

    contentItem: Item {
        Face { ground: root.rest; ink: root.tone.text }

        Item {
            clip: true
            y: root.standing ? root.height - height : 0
            width: root.standing ? root.width : Math.round(root.width * level.value)
            height: root.standing ? Math.round(root.height * level.value) : root.height
            Face { y: -parent.y; ground: root.tone.selected; ink: root.tone.textOnSelected; filled: true }
        }
    }

    // Only there to be dragged, a click does nothing
    Dragging { active: area.pressed }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.usable
        cursorShape: root.usable && root.enabled ? Qt.OpenHandCursor : Qt.ArrowCursor
        preventStealing: true
        property real rolled: 0
        // Moves with the hand from where the value was, so touching it never makes the volume jump
        property point start
        property real before: 0
        onPressed: mouse => { root.forceActiveFocus(Qt.MouseFocusReason); start = Qt.point(mouse.x, mouse.y); before = root.value }
        onPositionChanged: mouse => root.put(before + (root.standing ? (start.y - mouse.y) / root.height : (mouse.x - start.x) / root.width))
        onDoubleClicked: root.doubleClicked()
        onWheel: wheel => {
            rolled += wheel.angleDelta.y
            const notches = Math.trunc(rolled / 120)
            rolled -= notches * 120
            if (notches) root.put(root.value + notches * 0.05)
        }
    }

    FocusRing { targetRadius: root.radius }
}
