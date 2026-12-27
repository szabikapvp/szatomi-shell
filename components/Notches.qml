import QtQuick

// The wheel over something it changes: `turned` for each whole notch, up is more than 0. A touchpad adds up to notches
WheelHandler {
    id: root

    property real rolled: 0
    signal turned(int notches)

    // Without this only a mouse counts
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        rolled += event.angleDelta.y
        const notches = Math.trunc(rolled / 120)
        rolled -= notches * 120
        if (notches) turned(notches)
    }
}
