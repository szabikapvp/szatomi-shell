import QtQuick

import qs.components
import qs.config

// A number you watch: large at the top, its name at the bottom, and square dots between them when there's room
Box {
    id: root

    property string number: ""
    property string unit: "%"
    property string name: ""
    property string glyph: ""
    property var values: []
    // Squares instead of columns, for what doesn't change by the second: 0 to 1
    property real part: -1
    property bool alarming: false
    property string page: ""

    acts: page != ""
    tip: w == 1 ? name : ""
    onClicked: pageRequested(page)

    contentItem: Item {
        Row {
            id: value
            x: Settings.space3
            y: root.h > 1 ? Settings.space3 : root.w == 1 ? Settings.px(10) : (parent.height - height - word.height) / 2
            readonly property string kind: root.w == 1 ? "h3" : "h2"
            StyledText { kind: value.kind; tone: root.ground; text: root.number; color: root.alarming ? root.ground.errorText : root.ground.text }
            // Left out where large text has no room for it
            StyledText { visible: text != "" && (root.w > 1 || Settings.textScale <= 120); kind: value.kind; quiet: true; tone: root.ground; text: root.unit }
        }

        Icon { visible: root.w == 1; x: Settings.space3; y: parent.height - height - Settings.space3; name: root.glyph; tone: root.ground; color: root.ground.muted }

        DotChart {
            visible: root.h > 1 && root.part < 0
            x: Settings.space3
            width: parent.width - Settings.space3 * 2
            anchors.bottom: word.top
            anchors.bottomMargin: Settings.space2
            // Fewer rows when large text needs the room
            rows: Math.max(1, Math.min(6, Math.floor((word.y - value.y - value.height - Settings.space1) / cell)))
            values: root.values
            ink: root.ground.text
        }

        DotChart {
            visible: root.lengthy && root.part < 0
            x: root.aside
            width: parent.width - x - Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            rows: Math.max(1, Math.floor((parent.height - Settings.space3 * 2 + Settings.dot(gap)) / cell))
            values: root.values
            ink: root.ground.text
        }
        DotRow {
            visible: root.lengthy && root.part >= 0
            x: root.aside
            anchors.verticalCenter: parent.verticalCenter
            count: Math.max(1, Math.floor((parent.width - x - Settings.space3 + spacing) / (Settings.dot(dot) + spacing)))
            value: root.part
            color: root.alarming ? Colors.error : root.ground.text
        }

        DotRow {
            visible: root.h > 1 && root.part >= 0
            x: Settings.space3
            anchors.bottom: word.top
            anchors.bottomMargin: Settings.space2
            count: 13
            value: root.part
            color: root.alarming ? Colors.error : root.ground.text
        }

        StyledText {
            id: word
            visible: root.w > 1
            x: Settings.space3
            y: root.h > 1 ? parent.height - height - Settings.space3 : value.y + value.height
            width: parent.width - Settings.space3 * 2
            elide: Text.ElideRight
            quiet: true
            tone: root.ground
            text: root.name
        }
    }
}
