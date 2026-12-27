import QtQuick
import QtQuick.Templates as T

import qs.config

// A place that scrolls up and down. The wheel moves it by three rows as a small thing, a touchpad moves it directly
Flickable {
    id: root

    property var tone: Colors.plain
    readonly property real furthest: Math.max(0, contentHeight - height)

    clip: true
    contentWidth: width
    boundsBehavior: Flickable.DragOverBounds
    interactive: false
    T.ScrollBar.vertical: ScrollBar { tone: root.tone }

    Wheel { view: root }
}
