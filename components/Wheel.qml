import QtQuick

import qs.config
import qs.utils

// The wheel over a list: three rows for a notch, as a small thing. A touchpad moves it directly
WheelHandler {
    id: root

    required property Flickable view
    readonly property real furthest: Math.max(0, view.contentHeight - view.height)

    readonly property Spring glide: Spring { onValueChanged: if (running) root.view.contentY = value }

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        if (event.pixelDelta.y != 0) {
            glide.stop()
            view.contentY = Math.max(0, Math.min(furthest, view.contentY - event.pixelDelta.y))
            return
        }
        const from = glide.running ? glide.to : view.contentY
        if (!glide.running) glide.value = view.contentY
        glide.to = Math.max(0, Math.min(furthest, from - event.angleDelta.y / 120 * Settings.row * 3))
        glide.animate()
    }
}
