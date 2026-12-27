import QtQuick

import qs.components
import qs.config

// A field of characters that drifts by itself, or nothing at all when power is saved. A key or a movement ends it
FocusScope {
    id: root

    signal woken()

    Rectangle { anchors.fill: parent; color: Settings.powerSaver ? "#000000" : Colors.bg }
    Ascii { anchors.fill: parent; visible: !Settings.powerSaver; drift: root.visible; reacts: false }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        acceptedButtons: Qt.AllButtons
        // The first position isn't a movement
        property point first: Qt.point(-1, -1)
        onPositionChanged: event => {
            if (first.x < 0) first = Qt.point(event.x, event.y)
            else if (Math.hypot(event.x - first.x, event.y - first.y) > 5) root.woken()
        }
        onPressed: root.woken()
        onWheel: root.woken()
    }
    Keys.onPressed: event => { root.woken(); event.accepted = true }
}
