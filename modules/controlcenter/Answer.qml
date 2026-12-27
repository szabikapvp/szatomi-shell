import QtQuick

import qs.components
import qs.config
import qs.services

// What the assistant says, right on the panel: the question in gray and the answer below it
Item {
    id: root

    implicitHeight: Math.min(words.height, Settings.px(320)) + Settings.space2 * 2

    Scroller {
        id: view
        anchors.fill: parent
        anchors.margins: Settings.space2
        // In line with the text of the rows
        anchors.leftMargin: Settings.px(14)
        anchors.rightMargin: Settings.space4
        tone: Colors.ground
        contentHeight: words.height
        // Follows what is being written
        onContentHeightChanged: if (Assistant.thinking) contentY = furthest
        Column {
            id: words
            width: parent.width
            spacing: Settings.space2
            StyledText { tone: Colors.ground; width: parent.width; wrapMode: Text.Wrap; quiet: true; text: Assistant.question }
            Wait { visible: Assistant.thinking && Assistant.answer == ""; running: visible }
            StyledText { tone: Colors.ground; visible: text != ""; width: parent.width; wrapMode: Text.Wrap; text: Assistant.answer }
            StyledText { tone: Colors.ground; visible: text != ""; width: parent.width; wrapMode: Text.Wrap; color: Colors.ground.errorText; text: Assistant.problem }
        }
    }
}
