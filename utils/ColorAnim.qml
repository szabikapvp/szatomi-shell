import QtQuick

import qs.config
import qs.values

// For Behaviors on color, the one thing with a fixed time
ColorAnimation {
    duration: Settings.colorTime
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Szatomi.colorCurve
}
