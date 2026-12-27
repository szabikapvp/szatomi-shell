import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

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

    Spring {
        id: glide
        onValueChanged: if (running) root.contentY = value
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.pixelDelta.y != 0) {
                glide.stop()
                root.contentY = Math.max(0, Math.min(root.furthest, root.contentY - event.pixelDelta.y))
                return
            }
            const from = glide.running ? glide.to : root.contentY
            if (!glide.running) glide.value = root.contentY
            glide.to = Math.max(0, Math.min(root.furthest, from - event.angleDelta.y / 120 * Settings.row * 3))
            glide.animate()
        }
    }
}
