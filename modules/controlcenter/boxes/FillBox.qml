import QtQuick

import qs.components
import qs.config

// A tall block that fills up: volume, brightness, the microphone. Lies down when it's wide
Block {
    id: root

    property int w: 1
    property int h: 1
    property bool on: false
    property bool round: false
    property bool acts: true
    property string name: ""
    property string page: ""

    signal pageRequested(string page)
    signal done()
    signal switched()

    standing: h > 1
    rest: Colors.surface
    radius: Settings.radiusBox
    // One cell has no room for the sign beside large text
    words: Math.round(value * 100) + (w > 1 || Settings.textScale <= 120 ? "%" : "")
    Accessible.name: name

    TapHandler { acceptedButtons: Qt.RightButton; onTapped: if (root.page != "") root.pageRequested(root.page) }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.switched() }
    Tooltip { text: root.name; target: root; wanted: hover.hovered }
    HoverHandler { id: hover }
}
