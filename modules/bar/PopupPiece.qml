import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.config
import qs.services
import qs.utils

// The small piece of bar that carries the quick pop-up where there is no bar: in fullscreen, while a wallpaper is chosen, and on other displays
PanelWindow {
    id: root

    required property var modelData
    property bool barred: false
    readonly property bool wanted: Popups.shown && Popups.display == modelData.name && (!barred || Fullscreen.coversBar(modelData))

    screen: modelData
    visible: wanted || rise.value > 0
    color: "transparent"
    implicitWidth: Settings.px(248)
    implicitHeight: Settings.control + Settings.space2
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: !Settings.barOnTop; top: Settings.barOnTop }
    mask: Region {}
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay

    Spring { id: rise; to: root.wanted ? 1 : 0; epsilon: 0.005; kind: root.wanted ? "panel" : "panelClose" }

    Rectangle {
        width: parent.width
        height: parent.height
        y: (Settings.barOnTop ? -1 : 1) * height * (1 - rise.value)
        color: Colors.bg
        topLeftRadius: Settings.barOnTop ? 0 : Settings.radiusFloat
        topRightRadius: topLeftRadius
        bottomLeftRadius: Settings.barOnTop ? Settings.radiusFloat : 0
        bottomRightRadius: bottomLeftRadius
        PopupBlock { anchors.centerIn: parent; wanted: root.wanted || rise.value > 0 }
    }
}
