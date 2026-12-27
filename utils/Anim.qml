import QtQuick

import qs.config

// For Behaviors on small things: a switch, a press, a row that makes room. Larger things and anything that can be
// caught use Spring
NumberAnimation {
    property bool closing: false

    duration: Settings.still ? 0 : Math.round(Settings.springs[closing ? "smallClose" : "small"].response * 1273 * Settings.motionFactor)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Settings.springCurve
}
