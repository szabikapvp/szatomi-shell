import QtQuick

import qs.components
import qs.config
import qs.services

// A month, with today in red. The wheel and the arrows go to other months, a click on the name comes back
Item {
    id: root

    // On the board: no arrows, and the days fill the height there is
    property bool small: false
    property real tall: 0

    property date first: new Date(Clock.now.getFullYear(), Clock.now.getMonth(), 1)
    readonly property bool present: first.getMonth() == Clock.now.getMonth() && first.getFullYear() == Clock.now.getFullYear()
    readonly property int before: (first.getDay() - Settings.firstWeekday + 7) % 7
    readonly property int length: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((before + length) / 7)

    function go(by) { first = by == 0 ? new Date(Clock.now.getFullYear(), Clock.now.getMonth(), 1) : new Date(first.getFullYear(), first.getMonth() + by, 1) }

    implicitHeight: column.height

    WheelHandler {
        property real rolled: 0
        onWheel: event => {
            rolled += event.angleDelta.y
            const notches = Math.trunc(rolled / 120)
            rolled -= notches * 120
            if (notches) root.go(-notches)
        }
    }

    Column {
        id: column
        width: parent.width
        spacing: Settings.space1

        Item {
            width: parent.width
            height: root.tall > 0 ? Settings.line("action") : Settings.control
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                kind: "action"
                text: Qt.locale("en_US").toString(root.first, root.first.getFullYear() == Clock.now.getFullYear() ? "MMMM" : "MMMM yyyy")
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.go(0) }
            }
            Row {
                visible: root.tall == 0
                anchors.right: parent.right
                Button { kind: "quiet"; glyph: "chevron-left"; tip: "Last month"; onClicked: root.go(-1) }
                Button { kind: "quiet"; glyph: "chevron-right"; tip: "Next month"; onClicked: root.go(1) }
            }
        }

        Grid {
            columns: 7
            width: parent.width
            Repeater {
                model: 7 + root.weeks * 7
                Item {
                    id: cell
                    required property int index
                    readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), index - 7 - root.before + 1)
                    readonly property bool heading: index < 7
                    readonly property bool inside: day.getMonth() == root.first.getMonth()
                    readonly property bool today: !heading && day.toDateString() == Clock.now.toDateString()
                    width: Math.floor(root.width / 7)
                    height: root.tall > 0 ? Math.floor((root.tall - Settings.line("action") - Settings.space1) / (root.weeks + 1)) : Settings.line("bodySm") + Settings.space2
                    StyledText {
                        anchors.centerIn: parent
                        kind: cell.heading || root.small ? "label" : cell.today ? "action" : "bodySm"
                        text: cell.heading ? ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"][(cell.index + Settings.firstWeekday) % 7] : cell.day.getDate()
                        color: cell.heading ? Colors.muted : cell.today ? Colors.plain.accentText : cell.inside ? Colors.text : Colors.faint
                    }
                }
            }
        }
    }
}
