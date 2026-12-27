import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

// Thin, on top of the content, and gone 800 ms after scrolling. Twice as wide while the pointer is on it
T.ScrollBar {
    id: root

    property var tone: Colors.plain
    readonly property bool wide: hovered || pressed
    property bool recent: false

    policy: size < 1 ? T.ScrollBar.AsNeeded : T.ScrollBar.AlwaysOff
    minimumSize: 0.05
    padding: Settings.space1
    implicitWidth: Settings.px(8) + padding * 2
    visible: size < 1

    onPositionChanged: { recent = true; idle.restart() }
    Timer { id: idle; interval: 800; onTriggered: root.recent = false }

    HoverHandler { cursorShape: root.wide ? Qt.OpenHandCursor : Qt.ArrowCursor }
    Dragging { active: root.pressed }

    contentItem: Item {
        visible: root.recent || root.wide
        Rectangle {
            anchors.right: parent.right
            width: Settings.px(root.wide ? 8 : 4)
            height: parent.height
            radius: Settings.radiusMark
            color: root.wide ? root.tone.muted : root.tone.controlOff
            Behavior on width { Anim {} }
        }
    }
}
