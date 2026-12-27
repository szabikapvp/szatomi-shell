import QtQuick

import qs.config

// A line with a mark at both ends and the size in its middle. Lies along the width, or stands along the height
Item {
    id: root

    property string text: ""
    property bool standing: false
    property var tone: Colors.ground
    readonly property int length: standing ? height : width

    implicitWidth: standing ? Settings.px(16) : 0
    implicitHeight: standing ? 0 : Settings.px(16)

    Item {
        anchors.centerIn: parent
        width: root.length
        height: Settings.px(16)
        rotation: root.standing ? -90 : 0

        // Too short for its marks, only the size is left
        component Part: Rectangle { visible: root.length >= words.width + Settings.space2; color: root.tone.text; anchors.verticalCenter: parent.verticalCenter }
        Part { width: Settings.hairline; height: Settings.px(10) }
        Part { anchors.right: parent.right; width: Settings.hairline; height: Settings.px(10) }
        Part { width: Math.max(0, (parent.width - words.width) / 2 - (root.text == "" ? 0 : Settings.space1)); height: Settings.hairline }
        Part { anchors.right: parent.right; width: Math.max(0, (parent.width - words.width) / 2 - (root.text == "" ? 0 : Settings.space1)); height: Settings.hairline }
        StyledText { id: words; anchors.centerIn: parent; kind: "label"; tone: root.tone; text: root.text }
    }
}
