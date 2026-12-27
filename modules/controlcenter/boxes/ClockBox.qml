import QtQuick

import qs.components
import qs.config
import qs.services

// Round, with a red second hand. In one row there's no room for a circle, so it's in numbers
Box {
    id: root
    round: h > 1
    acts: false
    property bool counted: false
    function count(on) { if (on == counted) return; counted = on; Clock.watchers += on ? 1 : -1 }
    onVisibleChanged: count(visible && h > 1)
    onHChanged: count(visible && h > 1)
    Component.onCompleted: count(visible && h > 1)
    Component.onDestruction: count(false)

    contentItem: Item {
        Dial { visible: root.h > 1; anchors.fill: parent; anchors.margins: Settings.px(13); clock: true; time: Clock.now; seconds: !Settings.still }
        Column {
            visible: root.h == 1
            x: Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            StyledText { kind: "h2"; text: Clock.time }
            StyledText { quiet: true; text: Clock.date }
        }
    }
}
