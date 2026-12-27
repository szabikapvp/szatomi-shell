import QtQuick

import qs.config

// A value that springs towards `to` from wherever it is and keeps its speed, so it can get a new goal at any moment.
// `kind` is one of Settings.springs. Only runs while it moves
FrameAnimation {
    id: root

    property real to: 0
    property real value: 0
    // Units per second. Set it before animate() to carry the speed of a hand into the spring
    property real velocity: 0
    property string kind: "small"
    readonly property var spring: Settings.springs[kind]
    readonly property real response: spring.response * Settings.motionFactor
    readonly property real damping: spring.damping
    // Close enough to rest, in the animated unit
    property real epsilon: 0.1
    // Goes straight to the goal
    property bool instant: Settings.still

    // At rest on the goal, after moving there or jumping. Not sent when it is stopped midway
    signal settled()

    Component.onCompleted: value = to
    onToChanged: animate()

    // Exact for a frame of any length, so it moves the same on every display. A stall only counts as a slow frame
    onTriggered: {
        const w = 2 * Math.PI / Math.max(response, 0.001)
        const t = Math.min(frameTime, 1 / 30)
        const x = value - to
        let distance, speed

        if (damping >= 1) {
            const b = velocity + w * x
            const e = Math.exp(-w * t)
            distance = e * (x + b * t)
            speed = b * e - w * distance
        } else {
            const z = damping * w
            const q = w * Math.sqrt(1 - damping * damping)
            const b = (velocity + z * x) / q
            const e = Math.exp(-z * t)
            const c = Math.cos(q * t)
            const s = Math.sin(q * t)
            distance = e * (x * c + b * s)
            speed = e * q * (b * c - x * s) - z * distance
        }

        // 60 times the distance is 6 px a second for a tenth of a pixel
        if (Math.abs(distance) < epsilon && Math.abs(speed) < epsilon * 60) {
            jump()
            return
        }
        velocity = speed
        value = to + distance
    }

    function animate() {
        if (instant) jump()
        else start()
    }

    function jump() {
        stop()
        velocity = 0
        value = to
        settled()
    }
}
