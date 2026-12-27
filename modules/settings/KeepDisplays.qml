import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// After a change that could leave a display dark: a question in the middle, and a line that gets shorter for as long as
// there is time. Without an answer everything goes back
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: modelData.name == Displays.mainScreen?.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    implicitWidth: Settings.px(360)
    implicitHeight: words.height + Settings.space4 * 2

    Rectangle {
        anchors.fill: parent
        radius: Settings.radiusBox
        color: Colors.surface
        focus: true
        Keys.onEscapePressed: Displays.revert()

        Column {
            id: words
            x: Settings.space4
            y: Settings.space4
            width: parent.width - Settings.space4 * 2
            StyledText { width: parent.width; wrapMode: Text.Wrap; kind: "h3"; text: "Keep these display settings?" }
            StyledText { quiet: true; text: Displays.remaining > 1000 ? `They go back in ${Math.round(Displays.remaining / 1000)} seconds.` : "They go back now." }
            Item { width: 1; height: Settings.space4 }
            Rectangle { width: parent.width * left.value; height: Settings.px(2); color: Colors.text }
            Item { width: 1; height: Settings.space4 }
            Row {
                anchors.right: parent.right
                spacing: Settings.space2
                Button { text: "Go back"; onClicked: Displays.revert() }
                Button { id: keep; focus: true; kind: "main"; text: "Keep"; onClicked: Displays.keep(); Component.onCompleted: forceActiveFocus() }
            }
        }
    }

    // Runs evenly, because it is time and not a movement
    FrameAnimation {
        id: left
        property real start: Date.now()
        property real value: 1
        running: true
        readonly property int whole: Displays.remaining
        onWholeChanged: start = Date.now() - (Settings.displayConfirmTimeout - whole)
        onTriggered: value = Math.max(0, 1 - (Date.now() - start) / Settings.displayConfirmTimeout)
    }
}
