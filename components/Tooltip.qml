import QtQuick
import Quickshell

import qs.config

// The name of what the pointer is on, then its shortcut. Appears after 500 ms, at once if another one was just open
Item {
    id: root

    property Item target: parent
    property string text: ""
    property var keys: []
    property bool wanted: text != "" && (target?.lit ?? false)
    property bool shown: false

    onWantedChanged: {
        if (wanted) {
            if (Tooltips.warm) shown = true
            else delay.restart()
        } else {
            delay.stop()
            if (shown) Tooltips.closed()
            shown = false
        }
    }

    Timer {
        id: delay
        interval: 500
        onTriggered: root.shown = root.wanted
    }

    LazyLoader {
        active: root.shown

        FloatWindow {
            target: root.target
            grabs: false
            open: true
            at: Qt.point(Math.round((root.target.width - width) / 2), -height - Settings.space2)
            box.radius: Settings.radiusMd
            // A key box is as far from the end as from above and below, a word gets more room
            readonly property int end: root.keys.length > 0 ? Settings.space1 : Settings.space2
            implicitWidth: Settings.space2 + row.implicitWidth + end
            implicitHeight: row.implicitHeight + Settings.space1 * 2

            Row {
                id: row
                x: Settings.space2
                anchors.verticalCenter: parent.verticalCenter
                spacing: Settings.space2

                StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "label"; tone: Colors.floating; text: root.text }
                KeyCaps { visible: root.keys.length > 0; keys: root.keys }
            }
        }
    }
}
