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
    // A picture in place of the icon, like an app's. It keeps its colors
    property string image: ""
    property string words: ""
    // What isn't filled. White on a board, control gray elsewhere
    property color rest: tone.control
    property var tone: Colors.plain
    property real radius: Settings.radiusMd
    property bool usable: true
    // A box on the board: a larger icon, and lying down a larger number, so both are about as far from the edges
    readonly property bool roomy: standing || height >= Settings.cell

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
            id: icon
            visible: !picture.visible
            readonly property real edge: root.standing ? (root.width - width) / 2 : (root.height - height) / 2
            x: edge
            y: root.standing ? root.height - height - edge : edge
            size: root.roomy ? Settings.iconSizeAlone : Settings.iconSize
            name: root.glyph
            filled: face.filled
            color: face.ink
        }

        Image {
            id: picture
            visible: status == Image.Ready
            x: icon.x
            y: icon.y
            width: icon.width
            height: icon.height
            source: root.image
            sourceSize: Qt.size(48, 48)
        }

        // At the other end, as far from it as from the edges beside it. Measured at the figures, not at their line
        StyledText {
            id: said
            visible: root.words != ""
            readonly property real edge: root.standing ? (root.width - usual.tightBoundingRect.width) / 2 : (root.height - usual.tightBoundingRect.height) / 2
            x: root.standing ? (root.width - width) / 2 : root.width - width - edge
            y: root.standing ? edge - (height - usual.tightBoundingRect.height) / 2 : (root.height - height) / 2
            kind: root.roomy && !root.standing ? "h2" : "bodySm"
            text: root.words
            color: face.ink
            // Of two figures, so it doesn't move while the value changes
            TextMetrics { id: usual; font: said.font; text: "00%" }
        }
    }

    contentItem: Item {
        // Beside each other, not on top of each other: at a round corner the lower one would show as a thin line
        readonly property int full: Math.round((root.standing ? root.height : root.width) * level.value)
        Item {
            clip: true
            x: root.standing ? 0 : parent.full
            width: root.width - x
            height: root.standing ? root.height - parent.full : root.height
            Face { x: -parent.x; ground: root.rest; ink: root.tone.text }
        }
        Item {
            clip: true
            y: root.standing ? root.height - height : 0
            width: root.standing ? root.width : parent.full
            height: root.standing ? parent.full : root.height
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
