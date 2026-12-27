import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.components
import qs.config

// A question of the computer in the middle of the screen. Everything else is darker and waits
PanelWindow {
    id: root

    property string title: ""
    property string detail: ""
    property int wide: 360
    default property alias content: inside.data

    signal cancelled()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Rectangle { anchors.fill: parent; color: Colors.veil.fill }
    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(Settings.wide(root.wide), root.width - Settings.space4 * 2)
        height: Math.min(root.height - Settings.space4 * 2, column.height + Settings.space4 * 2)
        radius: Settings.radiusBox
        color: Colors.surface
        clip: true

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.cancelled()
            Column {
                id: column
                x: Settings.space4
                y: Settings.space4
                width: parent.width - x * 2
                spacing: Settings.space3
                Column {
                    width: parent.width
                    StyledText { width: parent.width; wrapMode: Text.Wrap; kind: "h3"; text: root.title }
                    StyledText { visible: text != ""; width: parent.width; wrapMode: Text.Wrap; quiet: true; text: root.detail }
                }
                Column { id: inside; width: parent.width; spacing: Settings.space3 }
            }
        }
    }
}
