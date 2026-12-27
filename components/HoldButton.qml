import QtQuick

import qs.config

// For what can't be undone: held for 800 ms until it has filled with red. Letting go early empties it
Pressable {
    id: root

    property var ink: tone.errorText
    property real filled: 0
    signal confirmed()

    implicitWidth: label.implicitWidth + Settings.padding * 2
    implicitHeight: Settings.control
    Accessible.role: Accessible.Button

    // Enter has to be held too, so it doesn't click
    function press(event) { if (!event.isAutoRepeat) holding = true }
    property bool holding: false
    Keys.onReleased: event => {
        if (!event.isAutoRepeat && [Qt.Key_Return, Qt.Key_Enter].includes(event.key)) holding = false
    }
    onActiveFocusChanged: if (!activeFocus) holding = false
    readonly property bool held: enabled && (down || holding)

    FrameAnimation {
        running: root.held && root.filled < 1 || !root.held && root.filled > 0
        // Empties much faster than it fills
        onTriggered: {
            root.filled = Math.max(0, Math.min(1, root.filled + frameTime * 1000 / (root.held ? Settings.powerHoldTime : -120)))
            if (root.filled == 1 && root.held) {
                root.holding = false
                root.confirmed()
            }
        }
    }

    background: Rectangle {
        radius: root.radius
        color: root.lit ? root.tone.controlHover : root.tone.control
    }

    contentItem: Item {
        StyledText { id: label; anchors.centerIn: parent; kind: "action"; text: root.text; color: root.enabled ? root.ink : root.tone.faint }

        // The same shape and word in red and white, uncovered from the left, so both change exactly where the fill ends
        Item {
            width: parent.width * root.filled
            height: parent.height
            clip: true
            Rectangle {
                width: root.width
                height: root.height
                radius: root.radius
                color: Colors.error
                StyledText { anchors.centerIn: parent; kind: "action"; text: root.text; color: Colors.textOnError }
            }
        }
    }
}
