import QtQuick

import qs.components
import qs.config

// The bottom line: what the keys do with the selected row
Flow {
    id: root
    property var actions: []
    spacing: Settings.space3
    // How high it is with one line, also when there is nothing to press
    readonly property real line: one.implicitHeight
    KeyCaps { id: one; visible: false; keys: ["Enter"] }

    Repeater {
        model: root.actions
        Row {
            id: action
            required property var modelData
            spacing: Settings.space2
            KeyCaps { tone: Colors.ground; keys: action.modelData.keys }
            StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "label"; quiet: true; tone: Colors.ground; text: action.modelData.text }
        }
    }
}
