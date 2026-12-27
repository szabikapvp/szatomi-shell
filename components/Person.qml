import QtQuick

import qs.config

// Someone without a photo: 5 × 5 squares made from the name, the right half mirroring the left
Rectangle {
    id: root

    property string name: ""
    property var tone: Colors.plain
    readonly property int cell: Settings.dot(4) + Settings.dot(1)

    implicitWidth: Settings.px(32)
    implicitHeight: implicitWidth
    radius: Settings.radiusMd
    color: tone.control

    // FNV-1a, so close names still look different
    readonly property var bits: {
        let hash = 2166136261
        for (const letter of name) hash = Math.imul(hash ^ letter.codePointAt(0), 16777619) >>> 0
        hash = Math.imul(hash ^ hash >>> 15, 2246822519) >>> 0
        hash = (hash ^ hash >>> 13) >>> 0
        return Array.from({ length: 15 }, (_, i) => (hash >>> i & 1) == 1)
    }

    Grid {
        anchors.centerIn: parent
        columns: 5
        spacing: Settings.dot(1)
        Repeater {
            model: 25
            Rectangle {
                required property int index
                readonly property int column: index % 5
                width: Settings.dot(4)
                height: width
                color: root.bits[Math.floor(index / 5) * 3 + Math.min(column, 4 - column)] ? root.tone.text : "transparent"
            }
        }
    }
}
