import QtQuick
import Quickshell

// The pointer while something is dragged, also when it is ahead of what follows it: over everything in the window
Item {
    id: root

    property bool active: false
    property int shape: Qt.ClosedHandCursor

    // Only there while dragging: left in the window it brings the shell down when the window is hidden and shown again.
    // Not a HoverHandler: nothing is hovered while a button is down
    Loader {
        active: root.active
        sourceComponent: MouseArea {
            parent: root.QsWindow.contentItem
            anchors.fill: parent
            z: 1000
            acceptedButtons: Qt.NoButton
            cursorShape: root.shape
        }
    }
}
