import QtQuick

import qs.config

// One or two lowercase words. A state has a mark: "solid" done, "hatched" waiting, "red" failed or live
Rectangle {
    id: root

    property string text: ""
    property string mark: ""
    property var tone: Colors.plain

    implicitWidth: row.implicitWidth + Settings.px(6) * 2
    implicitHeight: Settings.tag
    radius: Settings.radiusSm
    color: tone.control

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Settings.space1

        Mark {
            visible: root.mark != ""
            anchors.verticalCenter: parent.verticalCenter
            kind: root.mark
            tone: root.tone
        }

        StyledText { kind: "label"; tone: root.tone; text: root.text }
    }
}
