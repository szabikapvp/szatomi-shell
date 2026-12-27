import QtQuick

import qs.config

// A shortcut on small gray boxes, one for each key. `keys` holds the words, like ["Super", "V"]
Row {
    id: root

    property var keys: []
    property var tone: Colors.floating

    spacing: Settings.px(3)

    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            implicitWidth: Math.max(implicitHeight, word.implicitWidth + Settings.space1 * 2)
            implicitHeight: Settings.tag
            radius: Settings.radiusSm
            color: root.tone.control
            StyledText { id: word; anchors.centerIn: parent; kind: "label"; tone: root.tone; text: parent.modelData }
        }
    }
}
