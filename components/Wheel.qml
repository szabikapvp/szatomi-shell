import QtQuick

import qs.config
import qs.utils

// The wheel over a list: three rows for a notch, as a small thing. A touchpad moves it directly. `sideways` is for a row
// that goes to the right, and `step` is how far a notch goes
WheelHandler {
    id: root

    required property Flickable view
    property bool sideways: false
    property real step: Settings.row * 3
    readonly property real furthest: Math.max(0, sideways ? view.contentWidth - view.width : view.contentHeight - view.height)
    // When two fingers moved it last
    property real touched: 0

    readonly property Spring glide: Spring { onValueChanged: if (running) root.put(value) }
    function put(to) { if (sideways) view.contentX = to; else view.contentY = to }

    // Qt calls every wheel on Wayland a touchpad, and its pixels come late. Only the angle is right: 120 for a notch, 8 for
    // each pixel of two fingers. Those rarely make exactly 120, and never without other numbers just before
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => { if (!sideways || event.angleDelta.x == 0) turn(event.angleDelta.y) }

    // A handler only hears one direction, so two fingers that move sideways need one of their own
    readonly property WheelHandler across: WheelHandler {
        parent: root.parent
        enabled: root.enabled && root.sideways
        orientation: Qt.Horizontal
        acceptedDevices: root.acceptedDevices
        onWheel: event => root.turn(event.angleDelta.x)
    }

    function turn(angle) {
        const now = Date.now(), at = sideways ? view.contentX : view.contentY
        if (angle % 120 != 0 || now - touched < 150) {
            touched = now
            glide.stop()
            put(Math.max(0, Math.min(furthest, at - angle / 8)))
            return
        }
        const from = glide.running ? glide.to : at
        if (!glide.running) glide.value = at
        glide.to = Math.max(0, Math.min(furthest, from - angle / 120 * step))
        glide.animate()
    }
}
