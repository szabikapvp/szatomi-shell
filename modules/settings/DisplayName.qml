import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// The name of a display on the display itself, while the page about them is open
PanelWindow {
    id: root
    required property var modelData
    readonly property bool on: Displays.highlighted == modelData.name
    screen: modelData
    color: "transparent"
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { bottom: true; left: true }
    margins { bottom: Settings.space5; left: Settings.space5 }
    implicitWidth: name.width + Settings.space4 * 2
    implicitHeight: name.height + Settings.space3 * 2
    mask: Region {}
    Rectangle {
        anchors.fill: parent
        radius: Settings.radiusBox
        color: root.on ? Colors.inverse : Colors.surface
        StyledText { id: name; anchors.centerIn: parent; kind: "h2"; color: root.on ? Colors.textOnInverse : Colors.text; text: Displays.current.find(config => config.name == root.modelData.name)?.label ?? root.modelData.name }
    }
}
