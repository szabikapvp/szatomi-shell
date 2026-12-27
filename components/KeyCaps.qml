import QtQuick

import qs.config

// A shortcut on small gray boxes, one for each key. `keys` holds the words, like ["Super", "V"]. The box carries the
// word, so the room beside it is in the box, and what stands around the boxes only needs `Settings.space1`
Row {
    id: root

    property var keys: []
    property var tone: Colors.floating

    spacing: Settings.px(3)

    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            // One letter is a square, as long as it fits
            implicitWidth: Math.max(implicitHeight, word.implicitWidth + (modelData.length == 1 ? Settings.space1 : Settings.space2) * 2)
            implicitHeight: Settings.tag
            radius: Settings.radiusSm
            color: root.tone.control
            StyledText { id: word; anchors.centerIn: parent; kind: "label"; tone: root.tone; text: parent.modelData }
        }
    }
}
