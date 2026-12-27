import QtQuick
import QtQuick.Shapes

import qs.config

// A dashed line around an empty place: where something came from, or where a file may be dropped
Shape {
    id: root

    property real radius: Settings.radiusFloat
    property color color: Colors.muted
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: root.color
        strokeWidth: Settings.hairline
        strokeStyle: ShapePath.DashLine
        dashPattern: [4, 3]
        fillColor: "transparent"
        PathRectangle { x: 0.5; y: 0.5; width: root.width - 1; height: root.height - 1; radius: Math.min(root.radius, root.height / 2) }
    }
}
