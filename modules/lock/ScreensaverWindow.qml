import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.config
import qs.services

// The screensaver of one display while the screen isn't locked
PanelWindow {
    id: root

    required property var modelData
    screen: modelData
    color: Colors.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    Screensaver { anchors.fill: parent; focus: true; onWoken: Idle.screensaver = false }
}
