import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// Two lines through the pointer on every display. A click sets where the autoclicker clicks, Esc leaves it
PanelWindow {
    id: root

    required property var modelData
    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: AutoClicker.cancelPick()

        // Black on a white edge, to be seen on anything
        component Line: Rectangle { visible: area.containsMouse; color: Colors.text; border.width: 1; border.color: Colors.bg }
        Line { x: Math.round(area.mouseX) - 1; width: 3; height: parent.height }
        Line { y: Math.round(area.mouseY) - 1; width: parent.width; height: 3 }

        Rectangle {
            visible: area.containsMouse
            x: Math.min(area.mouseX + Settings.space3, parent.width - width)
            y: Math.min(area.mouseY + Settings.space3, parent.height - height)
            width: words.width + Settings.space2 * 2
            height: words.height + Settings.space1 * 2
            radius: Settings.radiusFloat
            color: Colors.floating.fill
            StyledText { id: words; anchors.centerIn: parent; tone: Colors.floating; text: `${Math.round(area.mouseX)}, ${Math.round(area.mouseY)}` }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button == Qt.RightButton ? AutoClicker.cancelPick() : AutoClicker.finishPick(root.screen, mouse.x / width, mouse.y / height)
        }
    }
}
