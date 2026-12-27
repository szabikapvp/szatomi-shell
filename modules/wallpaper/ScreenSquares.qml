import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.services
import qs.utils

// The picture of one display that leaves in squares after light and dark changed
PanelWindow {
    id: root

    required property var modelData
    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    // Everything below works meanwhile
    mask: Region {}

    Squares {
        anchors.fill: parent
        shown: Scene.phase == "cover"
        from: Scene.display == root.modelData.name ? Scene.from : Qt.point(width / 2, height / 2)
        onSettled: if (Scene.phase == "leave") Scene.phase = ""
        ScreencopyView {
            anchors.fill: parent
            captureSource: root.modelData
            live: false
            onHasContentChanged: if (hasContent) Scene.ready()
        }
    }
}
