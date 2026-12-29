import QtQuick
import Quickshell.Widgets

import qs.config

// An album cover, or a dotted note where there is none
ClippingRectangle {
    id: root

    property string source: ""
    property int size: Settings.cell
    property var tone: Colors.plain

    readonly property bool ready: picture.status != Image.Loading

    implicitWidth: size
    implicitHeight: size
    radius: Settings.px(4)
    color: picture.status == Image.Ready ? "transparent" : tone.control

    Image {
        id: picture
        anchors.fill: parent
        source: root.source
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.size * 2, root.size * 2)
    }
    DotIcon { anchors.centerIn: parent; visible: picture.status != Image.Ready; name: "music-note-2"; size: root.size >= Settings.px(216) ? 144 : 72; scale: Math.min(1, root.size * 0.9 / width); ink: root.tone.text }
}
