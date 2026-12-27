import QtQuick

import qs.config

// A ring of ticks. As a dial: 60 of them, a red pointer at `value` and what has passed in gray. As a clock: 12 of them,
// two hands and a red second hand. It shows, it can't be turned
Item {
    id: root

    property bool clock: false
    // How much has passed, 0 to 1
    property real value: 0
    property date time
    property bool seconds: true
    // The number in the middle and the gray word under it
    property string number: ""
    property string word: ""
    property var tone: Colors.plain
    readonly property real middle: width / 2

    implicitWidth: Settings.px(156)
    implicitHeight: implicitWidth

    component Line: Item {
        id: line
        property real turn: 0
        // From the middle, as parts of the radius
        property real from: 0
        property real to: 1
        property real thick: 1
        property color color
        x: root.middle
        y: root.middle
        rotation: turn * 360
        transformOrigin: Item.TopLeft
        Rectangle {
            x: -width / 2
            y: -root.middle * line.to
            width: line.thick
            height: root.middle * (line.to - line.from)
            color: line.color
            antialiasing: true
        }
    }

    Repeater {
        model: root.clock ? 12 : 60
        Line {
            required property int index
            readonly property real part: index / (root.clock ? 12 : 60)
            readonly property bool long: root.clock || index % 5 == 0
            turn: part
            from: long ? 0.87 : 0.93
            thick: Settings.hairline
            color: !root.clock && part < root.value ? root.tone.faint : root.tone.text
        }
    }

    // Large text stops growing where it would touch the ticks
    Column {
        visible: root.number != ""
        anchors.centerIn: parent
        scale: Math.min(1, root.width * 0.72 / Math.max(1, width))
        StyledText { anchors.horizontalCenter: parent.horizontalCenter; kind: root.width >= Settings.px(240) ? "numLg" : root.width >= Settings.px(180) ? "num" : "h2"; tone: root.tone; text: root.number }
        StyledText { visible: root.word != ""; anchors.horizontalCenter: parent.horizontalCenter; kind: "label"; quiet: true; tone: root.tone; text: root.word }
    }

    Line {
        visible: !root.clock
        turn: root.value
        from: 0.8
        thick: Settings.dot(2)
        color: Colors.accent
    }

    Line {
        visible: root.clock
        turn: (root.time.getHours() % 12 + root.time.getMinutes() / 60) / 12
        to: 0.48
        thick: Settings.dot(4)
        color: root.tone.text
    }

    Line {
        visible: root.clock
        turn: (root.time.getMinutes() + root.time.getSeconds() / 60) / 60
        to: 0.74
        thick: Settings.dot(4)
        color: root.tone.text
    }

    Line {
        visible: root.clock && root.seconds
        turn: root.time.getSeconds() / 60
        to: 0.82
        thick: Settings.dot(2)
        color: Colors.accent
    }
}
