import QtQuick
import Quickshell.Io

import qs.config

// The word szatomi, in the color of the text
Image {
    id: root
    property color color: Colors.text
    property int size: Settings.px(56)
    height: size
    width: Math.round(size * 1360 / 288)
    sourceSize: Qt.size(width * 2, height * 2)
    readonly property FileView drawing: FileView { path: decodeURIComponent(Qt.resolvedUrl("../assets/szatomi-logo.svg").toString().replace(/^file:\/\//, "")); blockLoading: true }
    source: "data:image/svg+xml;utf8," + encodeURIComponent(drawing.text().replace(/currentColor/g, color.toString()))
}
