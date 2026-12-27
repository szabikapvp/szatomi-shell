import QtQuick
import Quickshell.Widgets
import "../../components"

import qs.old.config
import qs.services

// A song's or playlist's cover, cropped to fill. A music note stands in until it loads, or when there's none
ClippingRectangle {
    id: root

    // A file path, empty for none
    property string source
    // What stands in for a missing cover
    property string icon: "music"

    radius: Settings.radiusMd
    color: Colors.backgroundSubtle

    Icon {
        anchors.centerIn: parent
        visible: image.status != Image.Ready
        icon: root.icon
        size: Math.min(root.width, root.height) * 0.4
        color: Qt.alpha(Colors.text, 0.4)
    }

    Image {
        id: image

        anchors.fill: parent
        source: root.source != "" ? Music.fileUrl(root.source) : ""
        // Decoded at the size it's shown, covers can be much larger
        sourceSize.width: width
        sourceSize.height: height
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
