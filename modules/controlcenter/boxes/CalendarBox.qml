import QtQuick

import qs.components
import qs.config
import qs.services
import "../../barmenu"

// The month with today in red. In 2 × 1 only today
Box {
    id: root
    acts: false
    contentItem: Item {
        Column {
            visible: root.h == 1
            x: Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            StyledText { kind: "h2"; text: Clock.now.getDate(); color: Colors.plain.accentText }
            StyledText { quiet: true; text: Qt.locale("en_US").toString(Clock.now, "dddd") }
        }
        // With enough room the week around it
        Row {
            id: week
            readonly property int day: Math.floor(Math.min(Settings.wide(36), (root.width - Settings.wide(100) - Settings.space3) / 7))
            visible: root.lengthy && day >= Settings.wide(22)
            anchors.right: parent.right
            anchors.rightMargin: Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: 7
                Column {
                    id: day
                    required property int index
                    readonly property date date: new Date(Clock.now.getFullYear(), Clock.now.getMonth(), Clock.now.getDate() - (Clock.now.getDay() - Settings.firstWeekday + 7) % 7 + index)
                    readonly property bool today: date.toDateString() == Clock.now.toDateString()
                    width: week.day
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; kind: "label"; quiet: true; text: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"][day.date.getDay()] }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; kind: "label"; text: day.date.getDate(); color: day.today ? Colors.plain.accentText : Colors.text }
                }
            }
        }
        Loader {
            active: root.h > 1
            x: Settings.space3
            y: Settings.space2
            width: parent.width - Settings.space3 * 2
            sourceComponent: Month { small: root.w < 4; tall: root.height - Settings.space2 * 2 }
        }
    }
}
